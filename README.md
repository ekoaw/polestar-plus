# Polestar Plus

Personal tweaks and extra features for [Polestar](https://github.com/fitzforge/polestar)
on WoW Forever. It's a companion addon, so Polestar itself stays untouched.

## Install

Polestar must be installed. Link (or copy) this folder into the AddOns folder
as `polestar-plus`:

```sh
ln -s ~/Documents/github.com/ekoaw/polestar-plus \
  "<WoW>/_forever_/Interface/AddOns/polestar-plus"
```

Don't rename it to start with `Polestar_`: Polestar's update steps say to
delete every `Polestar_` folder.

Restart the game after adding it (`/reload` doesn't load new addons).

## Features

### Auto-follow "While you're here"

When Polestar's "While you're here" list shows a new quest line, the arrow
leads to it as if you had clicked it. When the line goes (done, out of reach,
or dismissed with right-click), the arrow goes back to the guide.

It follows pick-ups, quest objectives (kill, collect, use, click) and
hand-ins, including quests you picked up yourself that the guide doesn't use.
It never follows flight masters, vendors or gathering spots.

The arrow doesn't sway between lines. While it leads to one line, new or
nearer lines don't take it over. It moves on only when that line goes. The
same objective takes the arrow at most once every 5 minutes, so a line that
drops out of reach and comes back, or one you turned away from, doesn't pull
you back.

To skip the line the arrow leads to, right-click it ("Not now"). The arrow
goes back to the guide: the other lines showing at that moment aren't
followed. Lines that appear after that are followed as usual.

On by default. Switch it in Polestar's settings (Polestar Plus > While
you're here, "Auto-follow suggestions"), or with `/pp auto [on | off]`. It's
greyed out while Polestar's Dynamic Questing is off.

### Follow the quest you track

Track a quest (click it on the world map or in the quest tracker) and the
arrow leads to it, whatever state it is in:

- **Open objectives:** Polestar pins the quest, so it shows under "Along the
  way" while the guide window stays on your guide. When one objective is done,
  the arrow moves to the next.
- **Ready to hand in:** the arrow leads to the nearest NPC (or object) that
  takes it, from Polestar's quest database. If your guide is already heading
  to that hand-in, it just follows the guide.

Untrack it and the pin and the point go, and the arrow goes back to where it
was: the "While you're here" line it was following, or the guide. A quest you
had pinned yourself stays pinned, and a `/way` point of your own is left
alone.

This takes priority over auto-follow: while the tracked quest leads the arrow,
"While you're here" lines don't take it.

The hand-in's place comes from Polestar's quest database, which doesn't load
during a fight. If it isn't loaded yet, the arrow points to the hand-in once
the fight ends.

On by default. Switch it in Polestar's settings (Polestar Plus > Tracked
quest, "Follow the quest you track"), or with `/pp track [on | off]`.

## Settings

Polestar Plus has its own page in Polestar's settings window, last in the
Guiding group, with a section per feature.

![The Polestar Plus page in Polestar's settings, last under Guiding](docs/settings.png)

## Commands

`/pp` lists them.

## License

GPL-3.0-only, like Polestar.
