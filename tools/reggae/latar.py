"""Boomboxens reggae: stilbeskrivningar och låtarnas uppbyggnad. Bara instrumentalt, ingen sång någonstans.
Allt är skrivet för spelet, inga riktiga artister eller låtar som förlaga. Varje låt har en egen melodi som bär den:
tema, variation, avskalat parti och temat tillbaka. Två versioner (a, b) med olika arrangemang. Musiken görs av gor.py."""

BAND = "Blöta Vantar"

LATAR = {
    "stolslift": { # tungt och segt: fast i liften
        "titel": "Chair Nineteen", "langd": 160, "takt": (68, 80),
        "versioner": {
            "a": {"bpm": 72, "ton": "A minor",
                "stil": "Instrumental, no vocals. Slow, heavy 1970s roots reggae. A plaintive, hummable melodica melody carries the whole tune, answered by a warm trombone and saxophone section. One-drop drums with rimshot and dry hi-hat, deep round bass guitar up front, bubbling Hammond organ, choppy offbeat rhythm guitar, clavinet. Warm analog tape sound, spring reverb, roomy live band mix, patient and hypnotic.",
                "form": ["Intro - bass and drums", "Main Theme - melodica", "Theme Answer - horns", "Main Theme - melodica", "Variation - organ solo", "Breakdown - bass and drums", "Main Theme - melodica and horns", "Outro - melodica, fade out"]},
            "b": {"bpm": 76, "ton": "G minor",
                "stil": "Instrumental, no vocals. Deep 1970s roots reggae played by a tight live band. A proud, memorable horn section melody of trombone, trumpet and tenor saxophone leads the tune, with a lazy trombone solo in the middle. Huge warm bass line, cracking snare, one-drop drums, organ shuffle, offbeat piano and muted guitar skank, hand percussion. Tape saturation, spring reverb, a little tape echo, heavy and laid-back.",
                "form": ["Intro - drums and horns", "Main Theme - horns", "Verse - bass and organ", "Main Theme - horns", "Trombone Solo", "Breakdown - bass and percussion", "Main Theme - horns", "Outro - horns, fade out"]},
        },
    },
    "solstol": { # glatt och soligt: melodin ska gå att vissla
        "titel": "Folköl in the Sunshine", "langd": 150, "takt": (84, 100),
        "versioner": {
            "a": {"bpm": 90, "ton": "G major",
                "stil": "Instrumental, no vocals. Sunny, happy reggae with a simple, catchy steel pan melody that is easy to whistle, doubled by a clean bright lead guitar. Offbeat acoustic and electric guitar skank, bouncy melodic bass guitar, crisp one-drop drums, bubbling organ, cheerful trumpet answers, shaker and bongos. Clean, warm, modern mix, carefree summer afternoon mood.",
                "form": ["Intro - guitar", "Main Theme - steel pan", "Second Theme - lead guitar", "Main Theme - steel pan", "Variation - trumpet solo", "Breakdown - bass and bongos", "Main Theme - steel pan and guitar", "Outro - steel pan"]},
            "b": {"bpm": 94, "ton": "D major",
                "stil": "Instrumental, no vocals. Cheerful late 1960s rocksteady and early reggae, playful and bouncy. A bright, singable Hammond organ melody leads the tune, with a twangy clean lead guitar answering. Walking bass guitar, offbeat piano and guitar, light rimshot drums, tambourine, short brass hooks. Vintage studio sound, warm, lively and smiling.",
                "form": ["Intro - organ and drums", "Main Theme - organ", "Theme Answer - guitar", "Main Theme - organ", "Variation - guitar solo", "Breakdown - bass and tambourine", "Main Theme - organ and brass", "Outro - organ"]},
        },
    },
    "dub": { # baslinjen är melodin
        "titel": "Slask Dub", "langd": 165, "takt": (66, 78),
        "versioner": {
            "a": {"bpm": 70, "ton": "E minor",
                "stil": "Instrumental, no vocals. Heavy 1970s dub reggae. An enormous, memorable deep bass line is the hook and repeats through the whole track. Sparse one-drop drums with crashing spring reverb and long echo on the snare, fragments of offbeat guitar and organ dropping in and out through tape echo, haunting melodica phrases, filtered hi-hats, dub siren. Mostly bass, drums and space, dark, slow, hypnotic.",
                "form": ["Intro - drums and echo", "Main Theme - bass line", "Variation - melodica fragments", "Dub Breakdown - snare echo", "Main Theme - bass line", "Variation - organ and guitar echo", "Breakdown - bass and siren", "Main Theme - bass and melodica", "Outro - echo, fade out"]},
            "b": {"bpm": 74, "ton": "D minor",
                "stil": "Instrumental, no vocals. Steppers dub for a big sound system. Steady four-on-the-floor kick, a massive warm bass line with a strong simple hook, crisp rimshots with spring reverb, chopped piano and organ stabs echoing in stereo tape delay, trombone phrases fading away, bubbling synth effects. Minimal, spacious, heavy low end, meditative and powerful.",
                "form": ["Intro - kick and echo", "Main Theme - bass line", "Variation - trombone phrases", "Main Theme - bass line", "Dub Breakdown - piano echo", "Build - drums", "Main Theme - bass and trombone", "Outro - echo, fade out"]},
        },
    },
    "skicka": { # för stora hopp
        "titel": "Skicka!", "langd": 140, "takt": (94, 112),
        "versioner": {
            "a": {"bpm": 100, "ton": "F minor",
                "stil": "Instrumental, no vocals. Bouncy, high-energy 1990s style digital dancehall riddim. A bold, catchy brass riff leads the tune, answered by stabbing keyboard chords. Syncopated dancehall drum pattern with punchy kick and snapping snare, fat rolling synth bass, hand claps, timbales. Loud, tight club mix, confident and wild.",
                "form": ["Intro - drums", "Main Theme - brass riff", "Variation - keyboard stabs", "Main Theme - brass riff", "Breakdown - drums and claps", "Build", "Main Theme - brass riff", "Outro - drums"]},
            "b": {"bpm": 104, "ton": "C minor",
                "stil": "Instrumental, no vocals. Fast, playful modern dancehall party riddim. A plucky, addictive marimba-like synth melody is the hook, lifted by brass stabs. Hard bouncing kick and syncopated snare rhythm, deep sub bass, timbales, whistles and claps. Bright, punchy mix, joyful and energetic.",
                "form": ["Intro - synth", "Main Theme - synth melody", "Variation - brass stabs", "Main Theme - synth melody", "Breakdown - bass and percussion", "Build", "Main Theme - synth and brass", "Outro - synth"]},
        },
    },
}


def noter(v):
    """Uppbyggnaden som modellen läser där texten annars står. Bara rubriker, inga ord att sjunga."""
    return "[Instrumental]\n\n" + "\n\n".join(f"[{d}]" for d in v["form"])
