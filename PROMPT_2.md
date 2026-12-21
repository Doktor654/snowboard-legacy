# Runda 2: förbättra snowboardspelet

Spelet blev riktigt bra. Nu ska det förbättras, inte byggas om. Läs först igenom projektet och PROMPT.md. Behåll känslan, styrningen och det som redan fungerar. Commita innan du börjar och efter varje steg.

Allt märkt [F] är förslag som får justeras. Ställ dina frågor i en enda omgång innan du börjar, och välj inte själv design eller beteende som jag inte har angett.

## 1. Movement (börja här)

- **Bugg:** är jag på väg åt sidan när jag hoppar så nollställs det och jag hoppar rakt fram. Färdriktning, brädans vinkel och pågående rotation ska följa med ut i luften
- Vrid upp före hoppet: vänster spak åt ett håll medan ollien laddas ger snabbare spin
- Sväng från carven följer med in i rotationen
- Mer fart ger snabbare spin
- Gör hela körningen ännu mjukare: övergångar mellan kanter, lutningar, landningar och kameran. Leta efter hack, tvära hastighetsändringar och animationer som hoppar

Skriv ett test som visar att riktning och rotation bevaras vid hopp i olika vinklar.

## 2. Karaktär

- Allt görs fortfarande själv i Blender, inga nedladdade modeller, men med betydligt högre kvalitet
- Mer realistisk och clean: riktiga proportioner, ordentligt ansikte och händer, bättre viktning, texturer med veck, sömmar och slitage
- Jag älskar klädstilen. Behåll den, men gör om de flesta plaggen i högre kvalitet
- Inga kläder får gå igenom varandra eller kroppen i någon pose. Testa varje plaggkombination mot varje animation och rendera bilder
- Gå igenom alla poser och grabs. De ska se ut som något en människa kan göra. Jämför med hur riktiga snowboardåkare sitter i samma grab

## 3. Mer att välja på

- Fler brädor med egna tryck [F: minst 12]
- Fler kläder och swag: t-shirts, hoodies, jackor, byxor, mössor, kepsar, goggles, vantar [F: minst 5 av varje]
- Punkiga, smutsiga street-designs med påhittade märken. Varje design ska vara egen, inte bara en färgvariant

## 4. Ragdoll

Den hamnar i former en människa inte klarar. Sätt riktiga ledbegränsningar på varje led (knän och armbågar böjs bara åt ett håll, rimlig vridning i nacke, rygg och höft), dämpning och kollision mellan kroppsdelar. Övergången från animation till ragdoll ska behålla farten utan ryck. Testa många bails i olika fart och vinklar och kontrollera att ingen led går utanför gränsen.

## 5. Grafik och snö

- Samma 2000-talskänsla, men fräschare: skarpare texturer, bättre ljus, skuggor och kantutjämning
- Snön: mer struktur och glitter, tydliga spår och kanter efter carves
- Sprutet ska göras om helt: flera lager (fint puder, klumpar, dis), mjuka partiklar som inte skär i marken, mängd och riktning efter fart och kantvinkel, fin burst vid landning
- Håll 60 fps. Ta före- och efterbilder från samma kameravinklar

## 6. Menyer med kontroll

- De går för fort. Ett tryck ska vara exakt ett steg
- Håller man inne: vänta cirka 0,4 s, sedan cirka 6 steg per sekund [F]. Spaken ska ha rejäl dödzon
- Tydlig markering av valt föremål, namn och stor förhandsvisning som går att rotera med höger spak
- A väljer, B går tillbaka, LB och RB byter kategori [F]

## 7. Musik

- Fri musik i stil med 2000–2010: punk, hiphop och pop
- Endast spår med CC0 eller CC BY, från källan hos upphovspersonen eller ett etablerat arkiv. Kontrollera licensen för varje spår
- Visa mig listan med titel, artist, licens, storlek och källa och vänta på mitt ja innan du laddar ner
- Spara en CREDITS-fil och visa en lista i spelet
- Blanda spåren, visa titel och artist när en låt börjar, hoppa till nästa med styrkorset [F], egen volym

## 8. Ordning och klart när

Ordning: movement, ragdoll, karaktär och poser, kläder och brädor, menyer, snö och grafik, musik.

Efter varje steg: kör spelet, kör testerna, rendera bilder och granska dem kritiskt. Ser något konstigt ut, rätta det innan du går vidare. Avsluta med vad som är fixat, vad som inte blev bra och vad jag ska testa med kontrollen.
