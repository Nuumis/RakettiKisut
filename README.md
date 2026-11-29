# RakettiKisut

A small, warm and calm 3D game about a girl with cat ears on a tiny round planet.
Designed by a young Finnish game designer; built with [Godot 4.7](https://godotengine.org).
All in-game text is in Finnish.

## Pelaa / Play

Download **RakettiKisut.exe** from the [latest release](../../releases/latest) and double-click it.
Windows only. Windows may warn about an unknown app: choose *More info → Run anyway*.

| | Ohjain (PlayStation) | Näppäimistö |
|---|---|---|
| Liiku | vasen tikku | W A S D |
| Katso | oikea tikku | hiiri |
| Hyppää | ✕ | välilyönti |
| Käytä | □ | E |
| Juokse | ○ | Shift |
| Syö valittu | △ | F |
| Valitse | L1 / R1 | Q / R |
| Ammu (vaahtopyssy) | R2 tai △ | hiiri tai F |
| Tauko | Options | Esc |

## What's on the planet

A story: the old rocket is broken, and three cat friends (Mirri, Nöpö and Unikki) help fix it,
with fish, mushrooms and a magic stone from a meteor shot down with a foam blaster.
Then the rocket flies to a second planet.

Fishing in any water (ponds, a lake, rivers, night waters) with eight kinds of fish, a fish book,
rods and lures; a river to swim in and lily leaves to bounce on; mushrooms to pick (careful,
one kind gives a tummy ache); campfires for cooking; a kiosk, a goods shop and a clothes shop
with lots of jackets; her own home with a bed, a coat rack and furniture; a park with a swing,
trampoline, sandpit and play rocket; wandering cats that meow; a magic banana; a little steam
train to the night town on the far side of the planet; and three save slots.

## For developers

Everything is built from code at start-up: there are no art or sound files.
Open the folder in Godot 4.7.2. `scripts/world.gd` builds the world; `scripts/items.gd` lists
everything that can be bought, eaten and worn. Run the self-test with:

```
godot --headless --path . --fixed-fps 60 -- --nosave --selftest
```

Other developer flags are described at the top of `scripts/dev.gd`.
