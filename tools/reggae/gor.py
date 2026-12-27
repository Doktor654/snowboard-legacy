"""Gör boomboxens reggaelåtar med ACE-Step 1.5, lokalt och utan nät. Varje steg sparas, så en avbruten körning fortsätter där den slutade.

  P=C:/Users/Vikto/snowboard-music/venv/Scripts/python.exe
  $P tools/reggae/gor.py plan   stolslift a 1 2 3 4 [--cpu]    språkmodellen skriver låtens plan (5 koder per sekund)
  $P tools/reggae/gor.py ljud   stolslift a 1 2 3 4            planen blir ljud (wav 48 kHz)
  $P tools/reggae/gor.py lyssna stolslift a 1 2 3 4 [--cpu]    modellen hör på ljudet och skriver ner texten och takten den hör
Utan frön tas alla som har föregående steg klart. Sedan: valj.py mäter och mastrar."""
import difflib, json, os, re, socket, sys, time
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

from latar import LATAR
UT = ROT / "ut"; UT.mkdir(exist_ok=True)


def lugn():
    """Låg prioritet: spelet och de andra går före"""
    import ctypes
    k = ctypes.windll.kernel32; k.GetCurrentProcess.restype = ctypes.c_void_p
    k.SetPriorityClass(ctypes.c_void_p(k.GetCurrentProcess()), 0x4000)


def ledigt():
    import torch
    return torch.cuda.mem_get_info()[0] / 2 ** 30


def vanta(gb, minuter=480):
    """Väntar tills kortet har plats två gånger i rad. Rör aldrig någon annans körning."""
    ok = 0; t0 = time.time()
    while ok < 2:
        fritt = ledigt(); ok = ok + 1 if fritt >= gb else 0
        if ok < 2:
            if time.time() - t0 > minuter * 60: sys.exit("fick aldrig plats på kortet")
            print(f"  kortet har {fritt:.1f} GB ledigt, behöver {gb}", flush=True); time.sleep(5 if ok else 45)


def sprakmodell(cpu):
    import torch, acestep.llm_inference as li
    riktig = li.AutoModelForCausalLM.from_pretrained
    li.AutoModelForCausalLM.from_pretrained = lambda p, **k: riktig(p, dtype=torch.bfloat16, low_cpu_mem_usage=True, **k)
    if not cpu: vanta(5.2)
    h = li.LLMHandler()
    besked, ok = h.initialize(checkpoint_dir=str(ROT / "modell"), lm_model_path="acestep-5Hz-lm-1.7B", backend="pt", device="cpu" if cpu else "cuda", dtype=torch.bfloat16)
    if not ok: sys.exit(besked)
    return h


def ljudmodell():
    from acestep.handler import AceStepHandler
    vanta(5.8)
    h = AceStepHandler()
    besked, ok = h.initialize_service(project_root=str(ROT / "kod"), config_path="acestep-v15-turbo", device="cuda", offload_to_cpu=True, offload_dit_to_cpu=True)
    if not ok: sys.exit(besked)
    return h


def plan(lat, v, fron, cpu):
    import torch
    l = LATAR[lat]; s = l["versioner"][v]; h = None
    for fro in fron:
        f = UT / f"{lat}_{v}_{fro}.plan.json"
        if f.exists(): continue
        h = h or sprakmodell(cpu); torch.manual_seed(fro); t0 = time.time()
        r = h.generate_with_stop_condition(caption=s["stil"], lyrics=l["text"], infer_type="llm_dit", temperature=0.85, cfg_scale=2.0, top_p=0.9, target_duration=l["langd"],
            user_metadata={"bpm": s["bpm"], "keyscale": s["ton"], "timesignature": "4", "duration": l["langd"]}, use_cot_caption=True, use_cot_language=False)
        if not r.get("success"): print("  gick inte:", r.get("error")); continue
        f.write_text(json.dumps({"koder": r["audio_codes"], "meta": r["metadata"], "fro": fro}, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"plan {f.name}: {r['audio_codes'].count('<|audio_code')} koder på {time.time() - t0:.0f} s", flush=True)


def ljud(lat, v, fron):
    from acestep.inference import GenerationParams, GenerationConfig, generate_music
    l = LATAR[lat]; s = l["versioner"][v]; h = None
    for fro in fron:
        f = UT / f"{lat}_{v}_{fro}.wav"; pf = UT / f"{lat}_{v}_{fro}.plan.json"
        if f.exists() or not pf.exists(): continue
        p = json.loads(pf.read_text(encoding="utf-8")); h = h or ljudmodell(); t0 = time.time()
        par = GenerationParams(caption=s["stil"], lyrics=l["text"], audio_codes=p["koder"], vocal_language="en", bpm=s["bpm"], keyscale=s["ton"], timesignature="4", duration=l["langd"],
            inference_steps=8, shift=3.0, seed=fro, thinking=False, use_cot_metas=False, use_cot_caption=False, use_cot_language=False)
        r = generate_music(h, None, par, GenerationConfig(batch_size=1, use_random_seed=False, seeds=[fro], audio_format="wav"), save_dir=str(UT / "tmp"))
        if not r.success: print("  gick inte:", r.error); continue
        os.replace(r.audios[0]["path"], f)
        print(f"ljud {f.name} på {time.time() - t0:.0f} s", flush=True)


def _ord(t): return re.findall(r"[a-zåäö']+", re.sub(r"\[[^\]]*\]", " ", t.lower()))


def lyssna(lat, v, fron, cpu):
    todo = [n for n in fron if (UT / f"{lat}_{v}_{n}.wav").exists() and not (UT / f"{lat}_{v}_{n}.hort.json").exists()]
    utan = [n for n in todo if not (UT / f"{lat}_{v}_{n}.koder").exists()]
    if utan:
        import gc, torch
        h = ljudmodell()
        for n in utan: (UT / f"{lat}_{v}_{n}.koder").write_text(h.convert_src_audio_to_codes(str(UT / f"{lat}_{v}_{n}.wav")), encoding="utf-8")
        del h; gc.collect(); torch.cuda.empty_cache()
    h = None; ratt = _ord(LATAR[lat]["text"])
    for n in todo:
        import torch
        k = (UT / f"{lat}_{v}_{n}.koder").read_text(encoding="utf-8")
        if not k.startswith("<|audio"): print("  inga koder", n, k[:120]); continue
        h = h or sprakmodell(cpu); torch.manual_seed(1)
        m, _ = h.understand_audio_from_codes(k, temperature=0.3)
        hort = _ord(m.get("lyrics", "")); lik = sum(b.size for b in difflib.SequenceMatcher(None, ratt, hort, autojunk=False).get_matching_blocks()) / max(1, len(ratt))
        m["traff"] = round(lik, 3)
        (UT / f"{lat}_{v}_{n}.hort.json").write_text(json.dumps(m, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"hört {lat}_{v}_{n}: {lik:.0%} av orden, {m.get('bpm')} slag, {m.get('keyscale')}", flush=True)


if __name__ == "__main__":
    arg = [a for a in sys.argv[1:] if not a.startswith("--")]; cpu = "--cpu" in sys.argv
    steg, lat, v = arg[:3]; lugn()
    ands = {"plan": "", "ljud": ".plan.json", "lyssna": ".wav"}[steg]
    fron = [int(a) for a in arg[3:]] or sorted(int(p.name[len(f"{lat}_{v}_"):-len(ands)]) for p in UT.glob(f"{lat}_{v}_*{ands}"))
    if steg == "plan": plan(lat, v, fron, cpu)
    elif steg == "ljud": ljud(lat, v, fron)
    else: lyssna(lat, v, fron, cpu)
