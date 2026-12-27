"""Boomboxens reggae: texter och stilbeskrivningar. Allt är skrivet för spelet, inga riktiga artister eller låtar som förlaga.
Varje låt har två versioner (a, b) med samma text och olika arrangemang. Musiken görs av gor.py."""

BAND = "Blöta Vantar"

LATAR = {
    "stolslift": {
        "titel": "Chair Nineteen", "langd": 176, "takt": (70, 78),
        "text": """[Intro - horns]

[Verse 1]
Lift man went to get some coffee
Left me hanging in the breeze
Got a frozen pair of mittens
And a draught around my knees
Sun is sliding down the mountain
And the cable doesn't hum
Thirty metres up from nowhere
And I cannot feel my thumb

[Chorus]
Stuck in the chair (stuck in the chair)
Boots in the air (boots in the air)
Nobody there (nobody there)
And I got time to spare
Sakta, sakta, nice and slow
Hanging over all that snow

[Organ Solo]

[Verse 2]
There's a stranger sitting by me
Says he's called Lars-Göran Lind
Got a thermos and a sandwich
And a hat that caught the wind
We can holler till we're tired
We can rock it till it squeaks
Or just share a lukewarm folköl
He's been up here for two weeks

[Chorus]
Stuck in the chair (stuck in the chair)
Boots in the air (boots in the air)
Nobody there (nobody there)
And I got time to spare
Sakta, sakta, nice and slow
Hanging over all that snow

[Bridge]
Hey you skiers down below me
Tell the lift man where I am
Tell him bring another sandwich
Make it mustard, cheese and ham

[Chorus]
Stuck in the chair (stuck in the chair)
Boots in the air (boots in the air)
Nobody there (nobody there)
And I got time to spare
Sakta, sakta, nice and slow
Hanging over all that snow

[Outro - horns]
Sakta, sakta (chair nineteen)
Sakta, sakta (chair nineteen)
""",
        "versioner": {
            "a": {"bpm": 72, "ton": "A minor", "stil": "Slow, heavy 1970s roots reggae. One-drop drums with rimshot and dry hi-hat, deep round melodic bass guitar up front, bubbling Hammond organ, choppy offbeat rhythm guitar, clavinet, warm trombone and saxophone section. Soulful relaxed male lead vocal, clear English, with a three-part female backing trio answering in harmony. Warm analog tape sound, spring reverb, roomy live band mix, patient and hypnotic."},
            "b": {"bpm": 76, "ton": "G minor", "stil": "Deep 1970s roots reggae with a dry, close live-band sound. Steppers kick drum, cracking snare, huge warm sub bass line, offbeat piano and muted guitar skank, organ shuffle, melodica melody, hand percussion. Smoky weathered male lead vocal, warm and wry, clear English, male harmony group on the chorus. Tape saturation, spring reverb and a little tape echo, heavy and laid-back."},
        },
    },
    "solstol": {
        "titel": "Folköl in the Sunshine", "langd": 160, "takt": (86, 98),
        "text": """[Intro - guitar]

[Verse 1]
Boots are off and socks are steaming
On the wooden terrace rail
Got my nose all white with lotion
And my belly winter pale
Someone's grilling something crispy
Someone's snoring in the snow
I was going to do a backflip
That was hours and hours ago

[Chorus]
Folköl in the sunshine (hey!)
Yours is yours and mine's mine (hey!)
Lean the sun chair way on back
Pop another from the pack
Slopes can wait, the day is long
Everybody hum along

[Verse 2]
Put my board across two buckets
Now it's holding up the chips
There's a dog in someone's goggles
Licking mustard off his lips
Grandma's dealing cards for money
Grandpa's lost his other shoe
If you're looking for a hero
I'm not getting up for you

[Chorus]
Folköl in the sunshine (hey!)
Yours is yours and mine's mine (hey!)
Lean the sun chair way on back
Pop another from the pack
Slopes can wait, the day is long
Everybody hum along

[Bridge]
When the shadow hits the terrace
Pick your chair up, shuffle on
Chase the light around the cabin
Till the very last is gone

[Chorus]
Folköl in the sunshine (hey!)
Yours is yours and mine's mine (hey!)
Lean the sun chair way on back
Pop another from the pack
Slopes can wait, the day is long
Everybody hum along

[Outro - singalong]
Skål, skål, skål (skål, skål, skål)
Folköl in the sunshine
""",
        "versioner": {
            "a": {"bpm": 90, "ton": "G major", "stil": "Sunny, happy reggae pop singalong. Bright offbeat acoustic and electric guitar skank, bouncy melodic bass guitar, crisp one-drop drums, bubbling organ, cheerful trumpet and saxophone riffs, shaker and bongos. Friendly smiling male lead vocal in clear English, big crowd of friends singing the catchy chorus with hand claps. Clean warm modern mix, beach party on a snowy terrace."},
            "b": {"bpm": 94, "ton": "D major", "stil": "Cheerful late 1960s rocksteady and early reggae, playful and bouncy. Walking bass guitar, offbeat piano and guitar, organ shuffle, light snare rimshots, tambourine, bright brass hooks. Warm charming female lead vocal in clear English with sweet close vocal harmonies and a singalong group chorus. Vintage studio sound, warm and lively, everyone is smiling."},
        },
    },
    "dub": {
        "titel": "Slask Dub", "langd": 170, "takt": (66, 78),
        "text": """[Intro - drums and echo]

[Instrumental - bass and drums]

[Verse - echo vocal]
Drip, drip, off the roof
Slask in the shoe
Drip, drip, off the roof
Bass coming through

[Instrumental - dub breakdown]

[Melodica Solo]

[Verse - echo vocal]
Snow turns to water
Water turns to slask
Where did winter go now
Nobody ask

[Instrumental - bass and drums]

[Breakdown - echo and siren]

[Verse - echo vocal]
Drip, drip, off the roof
Slask in the shoe

[Instrumental - bass and drums]

[Outro - fade out]
""",
        "versioner": {
            "a": {"bpm": 70, "ton": "E minor", "stil": "Heavy instrumental 1970s dub reggae. Enormous deep sub bass line leads the track, sparse one-drop drums with crashing spring reverb on the snare, fragments of offbeat guitar and organ dropping in and out through long tape echo, haunting melodica, filtered hi-hats, dub siren. Only a few words of deep male vocal drowned in delay. Mostly bass, drums and space, dark, slow, hypnotic."},
            "b": {"bpm": 74, "ton": "D minor", "stil": "Digital steppers dub for a big sound system. Four-on-the-floor kick, massive warm sine bass line, crisp rimshots with spring reverb, chopped piano and organ stabs echoing in stereo tape delay, trombone phrases fading away, bubbling synth effects. Sparse echoing female vocal fragments. Minimal, spacious, heavy low end, meditative and powerful."},
        },
    },
    "skicka": {
        "titel": "Skicka!", "langd": 150, "takt": (94, 112),
        "text": """[Intro - airhorn]
Skicka! (skicka!)
Skicka! (skicka!)

[Verse 1]
Wax on the base and the knees down low
Point it at the kicker and away we go
Lip coming up like a big white wall
Mama on the phone but I can't take the call
Wind in the ears and the crowd gone small
Looking at the roof of the shopping mall
Hands on the board and I hold it tight
Hanging in the air until Tuesday night

[Chorus]
Skicka! (skicka!) Off the big jump
Skicka! (skicka!) Let the bass bump
Spin it all around, put it on the ground
Make the whole valley hear the landing sound

[Verse 2]
Björn in the snowcat waving his hat
Built us a jump out of this and that
Two old sofas and a garden gate
Nobody measured but it looks just great
Knees say no but the boots say yes
Landing on my feet or a little bit less
Snow in my collar and snow in my ear
Up on the lift again, see you up here

[Chorus]
Skicka! (skicka!) Off the big jump
Skicka! (skicka!) Let the bass bump
Spin it all around, put it on the ground
Make the whole valley hear the landing sound

[Breakdown - drums and claps]
Left side bröl (bröl!)
Right side bröl (bröl!)
Everybody bröl (bröl!)
One more time

[Chorus]
Skicka! (skicka!) Off the big jump
Skicka! (skicka!) Let the bass bump
Spin it all around, put it on the ground
Make the whole valley hear the landing sound

[Outro]
Skicka! (skicka!)
""",
        "versioner": {
            "a": {"bpm": 100, "ton": "F minor", "stil": "Bouncy, high-energy 1990s style dancehall. Syncopated digital dancehall drum pattern with punchy kick and snapping snare, fat rolling synth bass, stabbing offbeat keyboard chords, hand claps, airhorn, party atmosphere. Confident rhythmic male deejay vocal, half rapped and half sung, clear English, crowd shouting the hook back. Loud, tight, modern club mix."},
            "b": {"bpm": 104, "ton": "C minor", "stil": "Fast playful modern dancehall party track. Hard bouncing kick and syncopated snare rhythm, deep sub bass, plucky marimba-like synth hook, brass stabs, timbales, whistles and claps. Cheeky energetic female vocal, rhythmic chanting verses in clear English, gang vocals on a huge catchy hook. Bright punchy mix, joyful and wild."},
        },
    },
}
