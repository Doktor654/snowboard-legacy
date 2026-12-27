"""Gör boomboxens instrumentala reggaelåtar med ACE-Step 1.5, lokalt och utan nät. Varje steg sparas, så en avbruten körning fortsätter där den slutade.

  P=C:/Users/Vikto/snowboard-music/venv/Scripts/python.exe
  $P tools/reggae/gor.py plan   stolslift a 1 2 3 4 [--cpu]    språkmodellen skriver låtens plan (5 koder per sekund)
  $P tools/reggae/gor.py ljud   stolslift a 1 2 3 4            planen blir ljud (wav 48 kHz)
  $P tools/reggae/gor.py lyssna stolslift a 1 2 3 4 [--cpu]    modellen hör på ljudet och skriver ner takten och de ord den hör: hör den någon som sjunger faller låten
  $P tools/reggae/gor.py pass   stolslift,solstol,dub,skicka a,b 1 2 3 4 [--minuter 20]    allt på ett bokat pass på kortet: läser in
     språkmodellen i vanligt minne, väntar på filen ut/KOR, gör planer och ljud i tur och ordning, slutar i tid och släpper kortet
Utan frön tas alla som har föregående steg klart. Sedan: valj.py mäter och mastrar."""
import json, os, re, socket, sys, time
from pathlib import Path

ROT = Path(os.environ.get("SNOWBOARD_MUSIC", "C:/Users/Vikto/snowboard-music"))
os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", HF_HUB_DISABLE_TELEMETRY="1", DISABLE_TELEMETRY="1", DO_NOT_TRACK="1", PYTHONUTF8="1",
    ACESTEP_CHECKPOINTS_DIR=str(ROT / "modell"), PYTORCH_CUDA_ALLOC_CONF="expandable_segments:False", TOKENIZERS_PARALLELISM="false")
sys.path.insert(0, str(ROT / "kod")); sys.path.insert(0, str(Path(__file__).parent))
_koppla = socket.socket.connect
def _bara_hemma(s, adr):
    if isinstance(adr, tuple) and adr[0] not in ("127.0.0.1", "::1", "localhost"): raise OSError("inget nät här")
    return _koppla(s, adr)
socket.socket.connect = _bara_hemma

from latar import LATAR, noter
UT = ROT / "ut"; UT.mkdir(exist_ok=True)


def lugn(lag=True):
    """Låg prioritet: spelet och de andra går före. På ett bokat pass vanlig: en enda kärna matar kortet, och får den vänta står kortet still."""
    import ctypes
    k = ctypes.windll.kernel32; k.GetCurrentProcess.restype = ctypes.c_void_p
    k.SetPriorityClass(ctypes.c_void_p(k.GetCurrentProcess()), 0x4000 if lag else 0x20)


def spelar():
    """Är spelet igång? Då ska kortet vara spelarens."""
    import subprocess
    return b"SnowboardLegacy.exe" in subprocess.run(["tasklist", "/FI", "IMAGENAME eq SnowboardLegacy.exe", "/NH"], capture_output=True).stdout


def stig_undan():
    if spelar(): print("spelet startades: släpper kortet, kör om samma kommando sedan", flush=True); os._exit(3)


def ledigt():
    import torch
    return torch.cuda.mem_get_info()[0] / 2 ** 30


def vanta(gb, minuter=720):
    """Väntar tills kortet haft plats en stund i sträck (SNOWBOARD_LUGN sekunder, 240 om inget sägs): en annan körning kan vara
    mellan två omgångar och ska få sin plats tillbaka. Rör aldrig någon annans körning."""
    lugnt = float(os.environ.get("SNOWBOARD_LUGN", "240")); t0 = time.time(); sedan = None; sagt = 0.0
    while True:
        fritt = ledigt(); nu = time.time(); sedan = (sedan or nu) if fritt >= gb else None
        if sedan and nu - sedan >= lugnt: return
        if nu - t0 > minuter * 60: sys.exit("fick aldrig plats på kortet")
        if nu - sagt > 300: print(f"  kortet har {fritt:.1f} GB ledigt, behöver {gb}", flush=True); sagt = nu
        time.sleep(10)


def sprakmodell(cpu, hall=False):
    import torch, acestep.llm_inference as li
    riktig = li.AutoModelForCausalLM.from_pretrained
    li.AutoModelForCausalLM.from_pretrained = lambda p, **k: riktig(p, dtype=torch.bfloat16, low_cpu_mem_usage=True, **k)
    if not cpu and not hall: vanta(5.2)
    h = li.LLMHandler()
    besked, ok = h.initialize(checkpoint_dir=str(ROT / "modell"), lm_model_path="acestep-5Hz-lm-1.7B", backend="pt", device="cpu" if cpu else "cuda", dtype=torch.bfloat16, offload_to_cpu=hall)
    if not ok: sys.exit(besked)
    return h


def ljudmodell():
    from acestep.handler import AceStepHandler
    vanta(5.8)
    h = AceStepHandler()
    besked, ok = h.initialize_service(project_root=str(ROT / "kod"), config_path="acestep-v15-turbo", device="cuda", offload_to_cpu=True, offload_dit_to_cpu=True)
    if not ok: sys.exit(besked)
    return h


def plan(lat, v, fron, cpu, h=None):
    import torch
    l = LATAR[lat]; s = l["versioner"][v]
    for fro in fron:
        f = UT / f"{lat}_{v}_{fro}.plan.json"
        if f.exists(): continue
        h = h or sprakmodell(cpu); torch.manual_seed(fro); t0 = time.time()
        r = h.generate_with_stop_condition(caption=s["stil"], lyrics=noter(s), infer_type="llm_dit", temperature=0.85, cfg_scale=2.0, top_p=0.9, target_duration=l["langd"],
            user_metadata={"bpm": s["bpm"], "keyscale": s["ton"], "timesignature": "4", "duration": l["langd"]}, use_cot_caption=True, use_cot_language=False)
        if not r.get("success"): print("  gick inte:", r.get("error")); continue
        f.write_text(json.dumps({"koder": r["audio_codes"], "meta": r["metadata"], "fro": fro}, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"plan {f.name}: {r['audio_codes'].count('<|audio_code')} koder på {time.time() - t0:.0f} s", flush=True)


def ljud(lat, v, fron, h=None):
    from acestep.inference import GenerationParams, GenerationConfig, generate_music
    l = LATAR[lat]; s = l["versioner"][v]
    for fro in fron:
        f = UT / f"{lat}_{v}_{fro}.wav"; pf = UT / f"{lat}_{v}_{fro}.plan.json"
        if f.exists() or not pf.exists(): continue
        p = json.loads(pf.read_text(encoding="utf-8")); h = h or ljudmodell(); t0 = time.time()
        par = GenerationParams(caption=s["stil"], lyrics=noter(s), instrumental=True, audio_codes=p["koder"], vocal_language="unknown", bpm=s["bpm"], keyscale=s["ton"], timesignature="4", duration=l["langd"],
            inference_steps=8, shift=3.0, seed=fro, thinking=False, use_cot_metas=False, use_cot_caption=False, use_cot_language=False)
        r = generate_music(h, None, par, GenerationConfig(batch_size=1, use_random_seed=False, seeds=[fro], audio_format="wav"), save_dir=str(UT / "tmp"))
        if not r.success: print("  gick inte:", r.error); continue
        os.replace(r.audios[0]["path"], f)
        print(f"ljud {f.name} på {time.time() - t0:.0f} s", flush=True)


def slapp():
    import gc, torch
    gc.collect(); torch.cuda.empty_cache()


def bokat(latar, vers, fron, minuter):
    """Låt för låt i given ordning. Planerna tar mest tid, så varannan omgång blir ljud: avbryts passet finns det alltid något färdigt."""
    import torch
    start = UT / "KOR"; start.unlink(missing_ok=True); n = 0
    while n < 6: n = 0 if spelar() else n + 1; time.sleep(10) # en minut utan spel
    h = sprakmodell(False, hall=True); print("REDO, väntar på", start, flush=True)
    while not start.exists(): time.sleep(2)
    t0 = time.time(); slut = t0 + minuter * 60; langst = 60.0
    jobb = [(l, v, n) for l in latar for n in fron for v in vers]; finns = lambda j, a: (UT / f"{j[0]}_{j[1]}_{j[2]}{a}").exists()
    print(f"kör, {ledigt():.1f} GB ledigt", flush=True)
    # 55 % av tiden till planer, resten till inläsning av ljudmodellen och ljud
    h.llm.to("cuda")
    for j in jobb:
        if finns(j, ".plan.json"): continue
        stig_undan()
        if time.time() + langst > t0 + minuter * 60 * 0.55: break
        a = time.time(); plan(j[0], j[1], [j[2]], False, h); langst = time.time() - a
    h.llm.to("cpu"); h.llm = None; del h; slapp(); print(f"språkmodellen släppt efter {time.time() - t0:.0f} s", flush=True)
    m = ljudmodell(); print(f"ljudmodellen inne efter {time.time() - t0:.0f} s", flush=True); langst = 45.0
    for j in jobb:
        if not finns(j, ".plan.json") or finns(j, ".wav"): continue
        stig_undan()
        if time.time() + langst + 10 > slut: break
        a = time.time(); ljud(j[0], j[1], [j[2]], m); langst = time.time() - a
    for j in jobb: # koderna till lyssningen, om det finns tid kvar
        if finns(j, ".wav") and not finns(j, ".koder") and time.time() + 20 < slut: (UT / f"{j[0]}_{j[1]}_{j[2]}.koder").write_text(m.convert_src_audio_to_codes(str(UT / f"{j[0]}_{j[1]}_{j[2]}.wav")), encoding="utf-8")
    print(f"KLART efter {time.time() - t0:.0f} s, högst {torch.cuda.max_memory_allocated() / 2 ** 30:.1f} GB", flush=True)


def _ord(t): return [o for o in re.findall(r"[a-zåäö']+", re.sub(r"\[[^\]]*\]", " ", t.lower())) if o != "instrumental"]


def lyssna(lat, v, fron, cpu):
    todo = [n for n in fron if (UT / f"{lat}_{v}_{n}.wav").exists() and not (UT / f"{lat}_{v}_{n}.hort.json").exists()]
    utan = [n for n in todo if not (UT / f"{lat}_{v}_{n}.koder").exists()]
    if utan:
        import gc, torch
        h = ljudmodell()
        for n in utan: (UT / f"{lat}_{v}_{n}.koder").write_text(h.convert_src_audio_to_codes(str(UT / f"{lat}_{v}_{n}.wav")), encoding="utf-8")
        del h; gc.collect(); torch.cuda.empty_cache()
    h = None
    for n in todo:
        import torch
        stig_undan()
        k = (UT / f"{lat}_{v}_{n}.koder").read_text(encoding="utf-8")
        if not k.startswith("<|audio"): print("  inga koder", n, k[:120]); continue
        h = h or sprakmodell(cpu); torch.manual_seed(1)
        m, _ = h.understand_audio_from_codes(k, temperature=0.3)
        m["ord"] = len(_ord(m.get("lyrics", ""))) # 0 = ingen röst
        (UT / f"{lat}_{v}_{n}.hort.json").write_text(json.dumps(m, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"hört {lat}_{v}_{n}: {m['ord']} sjungna ord, språk {m.get('language')}, {m.get('bpm')} slag, {m.get('keyscale')}", flush=True)


if __name__ == "__main__":
    minuter = float(sys.argv.pop(sys.argv.index("--minuter") + 1)) if "--minuter" in sys.argv else 20.0
    arg = [a for a in sys.argv[1:] if not a.startswith("--")]; cpu = "--cpu" in sys.argv
    steg, lat, v = arg[:3]; lugn(steg != "pass")
    if steg == "pass": bokat(lat.split(","), v.split(","), [int(a) for a in arg[3:]] or [1, 2, 3, 4], minuter); sys.exit()
    ands = {"plan": "", "ljud": ".plan.json", "lyssna": ".wav"}[steg]
    fron = [int(a) for a in arg[3:]] or sorted(int(p.name[len(f"{lat}_{v}_"):-len(ands)]) for p in UT.glob(f"{lat}_{v}_*{ands}"))
    if steg == "plan": plan(lat, v, fron, cpu)
    elif steg == "ljud": ljud(lat, v, fron)
    else: lyssna(lat, v, fron, cpu)
