# Snowboardspel i Godot 4.8

Bygg ett snowboardspel i Godot 4.8 (GDScript), för Windows-PC med Xbox 360-kontroll. Hobbyprojekt, mest för mig själv. Gör så mycket som möjligt i ett svep.

Kontrollera först att Godot 4.8 och Blender finns installerade. 4.8 är ny, så slå upp i dokumentationen istället för att gissa på API:er.

Allt märkt [F] är förslag och startvärden som får justeras.

## 1. Känslan (viktigast av allt)

- Amped 2 i styrningen och snowboardkulturen, Skate 3 i attityden: sessiona en spot, nöta en linje, stilen spelar roll.
- Mer arcade än simulator: mycket airtime, stora tricks, förlåtande landningar, bail bara när man verkligen kommer snett.
- Väldigt clean körning. Spelet ska vara kul bara av att carva ner för backen utan att göra ett enda trick.

Får aldrig hända:
- studs eller skakningar på ojämn mark eller i skarvar mellan ytor
- att brädan glider i sidled utan anledning
- att man fastnar, klipper genom marken eller stannar tvärt mot en liten kant
- att en input tappas eller känns fördröjd
- att kameran rycker, snurrar med åkaren eller åker in i terrängen

## 2. Körfysik

- Egen arkadfysik: CharacterBody3D med flera raycasts (nos, mitt, svans) mot snön, ingen RigidBody för brädan
- Fart byggs av lutningen. Carve håller farten, sladd bromsar
- Kantgrepp: hastigheten följer brädans riktning mjukt, med mer sladd ju hårdare man svänger i hög fart
- Kroppen lutar in i svängen och knäna tar upp ojämnheter
- Switch (baklänges) fungerar fullt ut
- Hopp: A laddar, längre håll ger högre hopp. Släpp nära kanten ger extra pop [F]
- Input-buffer och coyote time på cirka 0,1 sekunder [F]
- Fysik i 120 Hz med interpolation [F]

## 3. Luft och landning

- Vänster spak ger spin och flip, diagonalt ger off-axis. Rotationen har tröghet men går att bromsa
- Lätt hjälp som riktar upp brädan strax före landning [F]
- Landning bedöms på vinkeln mellan bräda, färdriktning och underlag:
  - ren: under 20 grader, bonus
  - slarvig: 20–55 grader, wobble och tappad fart
  - bail: över 55 grader, eller grab som inte släppts [F]
- Bail ska se tungt ut men man ska vara igång igen inom 2 sekunder [F]

## 4. Styrning

| Knapp | Funktion |
|---|---|
| Vänster spak | sväng, spin, flip, balans på rails |
| A | ladda och släpp ollie |
| Höger spak i luften | grab |
| LT / RT | tweaka graben |
| Back | sätt session marker |
| Y | tillbaka till markern |
| Start | paus och kontrollista |

Grabs [F]: upp nose, ner tail, vänster melon, höger indy, snett upp-vänster method, snett upp-höger mute, snett ner-vänster stalefish, snett ner-höger seatbelt.

Höger spak ska ha rejäl dödzon och tydliga zoner så att fel grab aldrig triggas. Allt går genom Input Map. Visa en ruta med råa spakvärden i debugpanelen.

## 5. Rails och boxar

- Lätt magnetism när man landar nära [F]
- Balansmätare som styrs med vänster spak, svårare ju längre grinden är
- 50-50 och boardslide beroende på brädans vinkel
- Hoppa av med A när som helst och få in tricks ur grinden
- Farten ska kännas bevarad in och ut

## 6. Kamera

Låg följkamera bakom och lite vid sidan, mjuk fördröjning, lite bredare FOV i hög fart, lugn i luften så att tricket syns, liten skakning vid hård landning. Alla värden justerbara.

## 7. Banan

En liten park i en backe, 45–60 sekunder lång. Uppifrån och ner: uppvärmning med mjuka svängar, ett litet hopp, ett rail-parti, ett stort hopp, ett avslutande område med boxar och ett längre rail. Minst två linjer genom det mesta. Snabb återstart högst upp från pausmenyn.

## 8. Poäng och utmaningar

- Poäng för rotation, grab-längd, tweak, grind och ren landning
- Combo byggs så länge man kedjar tricks inom cirka 2 sekunder [F] och försvinner vid bail
- Samma trick igen ger mindre poäng
- Tricknamn visas på skärmen ("Switch 540 Method")
- 5–8 utmaningar knutna till spots, syns i världen och i pausmenyn. Sparas mellan körningar

## 9. Utseende och ljud

- 2000-tals Xbox: halvrealistiskt, lite grynigt, varmt låg sol, lång dimma
- Punkigt och smutsigt men fräscht: graffiti, klistermärken, rostiga rails, plywood, baggy kläder. Egna påhittade märken, inga riktiga
- HUD: liten, sliten fanzine-stil
- Spår i snön och snösprut (se om Trail3D i 4.8 passar)
- Egengenererade ljud: snön ska låta olika vid glid, carve och sladd, plus vind, pop, grind och landning. Mapp för egen musik

## 10. Modeller och animationer

Gör allt själv med Python-script i Blender (headless), exportera .glb och spara scripten. Inga nedladdade assets.

- Riggad åkare med mössa, goggles, stor jacka, baggy byxor
- Bräda med bindningar och eget tryck på undersidan
- Rails, boxar, hopp, liftstolpar, träd, containrar, skyltar
- Animationer: körning, sväng åt båda håll, crouch, ollie, spins, alla grabs med tweak, grinds, landning, wobble, bail

Händerna måste faktiskt nå brädan vid grabs och fötterna sitta kvar i bindningarna.

## 11. Arbetssätt

1. Ställ alla frågor du har i en enda omgång. Välj inte själv något om design eller beteende som jag inte har angett.
2. Visa arkitekturen kort och bygg sedan utan att stanna.
3. Lägg alla känslovärden i en Resource-fil och gör en debugpanel som ändrar och sparar dem live.
4. Ordning, och varje steg ska fungera innan nästa:
   1. körning på en testslänt med grå lådor
   2. hopp, luft och landning
   3. grabs
   4. rails
   5. banan
   6. poäng, utmaningar, session marker
   7. modeller, grafik, ljud
5. Testa efter varje steg: kör projektet, rätta fel och varningar, skriv automatiska tester som matar in inputs, rendera skärmbilder och förbättra det som ser dåligt ut.
6. Commita i git efter varje steg.

## 12. Klart när

- man kan köra hela banan uppifrån och ner utan buggar
- alla grabs och båda grind-typerna går att göra med kontrollen
- alla utmaningar går att klara
- spelet håller 60 fps
- du har skrivit vad som fungerar, vad som inte gör det, hur jag startar det och vilka värden jag ska ändra om känslan är fel
