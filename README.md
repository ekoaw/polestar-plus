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

It follows quest objectives (kill, collect, use, click) and hand-ins, including
quests you picked up yourself that the guide doesn't use. It never follows
pick-ups, flight masters, vendors or gathering spots.

The arrow doesn't sway between lines. While it leads to one line, new or
nearer lines don't take it over. It moves on only when that line goes. The
same objective takes the arrow at most once every 5 minutes, so a line that
drops out of reach and comes back, or one you turned away from, doesn't pull
you back.

To skip the line the arrow leads to, right-click it ("Not now"). The arrow
goes back to the guide: the other lines showing at that moment aren't
followed. Lines that appear after that are followed as usual.

On by default. Switch it in Polestar's settings, next to Polestar's own
"While you're here" settings (Guide > While you play > Dynamic Questing, as
"Auto-follow suggestions (Polestar Plus)"), or with `/pp auto [on | off]`.

![The Auto-follow toggle in Polestar's Dynamic Questing settings](docs/settings.png)

## Commands

`/pp` lists them.

## License

GPL-3.0-only, like Polestar.
