"""Vilka som pratar i Radio Skavsår när rösterna görs med VoxCPM2 (--rost vox).

Varje person har en förlaga: en inspelning (ref) och exakt vad som sägs i den (text). Alla repliker klonas från den.
Sägs exakt samma sak i ett klipp används förlagan själv, eller en bit av den (bitar, i sekunder).
Finns bara en beskrivning görs förlagan först. Filerna ligger utanför git, i mappen ROSTER (snowboard-roster i hemmappen).
"""
import os
ROSTER = os.environ.get('SKAVSAR_ROSTER') or os.path.join(os.path.expanduser('~'), 'snowboard-roster')
R = "God morgon! Klockan är, öh... ja, det är ljust ute i alla fall. Det är Ronny Halka här, på Radio Skavsår. Jag sov i skidförrådet i natt, och alltså... jag har aldrig mått bättre. Vilket säger en del om resten av mitt liv."
G = "Hallå, hallå! Korv-Göte här. Korv, tjugofem spänn. Korv med bröd, också tjugofem spänn. Men bröd utan korv? Åttio! ...Det är principen."
L = "Ja, hej... det är Gösta. Jag sitter i liften. Jaa, jag är på väg hem. Sen i tisdags."
B = "Är du blöt? Är du kall? Då har du redan Slask på dig! Slask. Kläder som släpper in naturen."
H = "Hej och välkommen till Hotell Slask. Vi har säng, och vi har dörr. I vissa rum har vi faktiskt båda. Frukosten serveras tills den är slut. Den är slut. Hotell Slask. Fem stjärnor... om man går ut och tittar upp."
P = "Pistrapport. Stora backen, öppen. Lilla backen, öppen. Berget... öppet, men det var inte vår idé. Barnbacken, stängd. Barnen vann. Ja. Slut på rapport."
S = "Radio Skavsår! Skavsår! Radio Skavsår!"
FOLK = {
    'dj': {'ref': 'prov/ronny_a_97.wav', 'text': R},
    'korv': {'ref': 'prov/gote_a_97.wav', 'text': G},
    'gosta': {'ref': 'prov/gosta_b_97.wav', 'text': L,
              'bitar': {"Ja, hej... det är Gösta. Jag sitter i liften.": (0., 4.), "Jaa, jag är på väg hem. Sen i tisdags.": (4.4, 9.)}},
    'rek': {'ref': 'prov/reklam_a_97.wav', 'text': B},
    'hot_a': {'text': H, 'hur': "A Swedish hotel receptionist, woman in her fifties, polite on the surface but completely worn out, dry deadpan delivery, small sighs, speaking naturally at the front desk"},
    'hot_b': {'text': H, 'hur': "A young Swedish woman working at a hotel front desk, soft friendly voice, a little too cheerful, smiling, chatty and natural"},
    'rob_a': {'text': P, 'hur': "A bored, slightly irritated Swedish man in his forties reading an announcement off a paper, flat tired voice, sighing, wants to go home, ordinary person"},
    'rob_b': {'text': P, 'hur': "A bored, grumpy middle-aged Swedish woman, municipal employee, reading a notice over a loudspeaker, annoyed and unimpressed, natural human voice"},
    # kören: ett gäng som ropar tillsammans
    'k_kille': {'text': S, 'hur': "A drunk happy young Swedish man shouting loudly with friends at an after-ski party"},
    'k_tjej': {'text': S, 'hur': "A young Swedish woman shouting loudly and happily, cheering with friends at a party"},
    'k_farbror': {'text': S, 'hur': "A big hearty older Swedish man bellowing loudly, cheering at a football match"},
    'k_unge': {'text': S, 'hur': "A teenage Swedish girl yelling with excitement, bright young voice"},
}
VAL = {'hot': 'hot_a', 'rob': 'rob_a'}  # vilken av de två förslagen som används
KOR = {'a': ['k_kille', 'k_tjej', 'k_farbror', 'k_unge'], 'b': ['dj', 'korv', 'gosta', 'k_tjej']}; KORVAL = 'a'
