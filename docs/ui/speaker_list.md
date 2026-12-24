<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Services](README.md#services)
<!-- /nav -->

# Speaker list

With Speech Bubbles on, each story line shows beside the figure that speaks it, with the speaker's
face in a pin that points at the figure, or its map sprite where the line shows no face:

![The postmaster's line in a bubble at his left, his map sprite in the pin that points at him](images/speech-sprite.png)

The framework finds that figure by itself, in this order:

1. the speaker list;
2. a party member who shows on the map, a pair such as "Pina & Pii" by the name of each half too,
   unless an actor bears just that name and the line shows no face of the pair's;
3. the event that runs the line, where its own name is the speaker or it shows one of the speaker's
   sheets, unless its own name is someone else and the speaker is another event's;
4. an event that shows a sheet of the line's face;
5. an event that shows a sheet of the speaker's name;
6. an event whose own name is the speaker.

An event's own name is that of the speaker on its page whose sheet it shows, as a page often opens
with another's line. Where it shows nobody's sheet, it is the first speaker on the page who is no
actor of the database. Where an event within three steps shows that speaker's sheet, it is the only
speaker on the page no such neighbor shows, and nobody where there is no one or several, or where
another neighbor could be them too. Party members do not count, except one the event is drawn as: a
companion's figure speaks for itself until the page has them join. Steps 4 and 5 leave out an event
whose own name is someone else.

Where several events fit a step, the only one within three steps of the event that runs the line
speaks, or of the player where that event shows no figure; of several there, or of all where none
is so near, the only one whose own name is the speaker. Where that does not tell them apart either,
nobody does: a speaker without a figure, one who is not on the screen and one who could be
any of several speak from a bubble in the middle of a screen half, without a pointer. The log names
the step that found each speaker, or why it found nobody.

![Alice, who is not on the map, speaks from a bubble without a point, her face in the round head on its corner](images/speech-half.png)

`UI.speaker` puts lines into the speaker list, which wins over every step after it. Use it where
the framework picks the wrong figure, or a figure where none speaks. A line is known by its map,
its event, the event's page as the editor numbers it, and which Show Text of the page it is,
counted from 1; without Show Texts the entry binds every named line of the page that no party
member speaks. The figure is the id of the event that shows the speaker, `:player`, `:this_event`
for the event that runs the lines, or `:box` for none, where a step after the list would point at a
wrong figure.

```ruby
UI.speaker(12, 37, 1, 40, [4])
```

This binds Hans's cry in the bunny scene, the fourth Show Text of the first page of event 37 on
map 12, to his figure, event 40. It answers whether the lines were bound; the log says why not. A
later entry for the same lines replaces the earlier one. The list holds for the whole game, so bind
lines once, as your mod loads.

An event may move the party to another map and speak on. Its lines keep the map the event started on
in the list, and a figure's event id means an event of that map, so after the move the entry shows
nobody. Name the new map after the Show Texts to bind such lines to a figure there:

```ruby
UI.speaker(12, 37, 1, 5, [9, 10], 7)
```

This binds the ninth and tenth Show Text of the same page to event 5 of map 7.

`UI.common_speaker` binds the lines of a common event the same way, by the common event's number
and which Show Text of it they are, on every map it runs on, called, started by an item or a skill,
or running by itself, or, given a map, on that map alone,
which wins over the entry for every map. An event's id as the figure needs the map; `:this_event`
does not, and is the event that called it, whichever that is.

```ruby
UI.common_speaker(360, :player, [1])
```

The list never uses the speaker's name or a command's place in the page: a translation renames the
speakers and wraps the text into more or fewer rows, which moves the commands, but it keeps the
Show Texts in their order.

The framework ships its own entries in `speakers.json`, a list of objects with `map`, `event` and
`page`, or `common` and maybe `map`, then `texts` (left out for all the lines), `figure` (a number,
`"player"`, `"this_event"` or `"box"`) and maybe `figure_map`, and a `speaker` for the reader and
the log. They name the figures the steps after the list leave out or take wrong, such as a warrior a
page calls by another name, or one of two look-alikes who turns before the line. An entry with Show
Texts wins over one without, so to replace a shipped entry that has some, name the same ones in
`UI.speaker`.

```json
{"map": 5, "event": 42, "page": 1, "texts": [1, 4, 7], "figure": 41, "show_texts": 8, "faces": [""], "speaker": "Guard"}
```

Two optional fields keep an entry from pointing at a wrong figure after an update of the game or in
a translation that adds or drops a line: `show_texts`, how many Show Texts the page or the common
event holds, and `faces`, the faces of the entry's lines, each the face file and the face's place in
it, such as `"slime_fc1/2"`, or `""` for a line without a face. Where the game's page holds another
number, or the line shows a face that is not in the list, the entry is skipped, the steps after the
list look for the speaker, and the log tells why.

## Where the sheets come from

The sheets of a face are those of the actors with that face, the face file itself where it is a
character sheet, and those the game's maps give it. The sheets of a name are those of the actors of
that name and those the game's maps give it.

While Speech Bubbles is on, from the title or from when it is turned on, the framework reads every
map of the game once, in the background. A page that shows a figure and whose only speaker besides
the hero is one name gives the figure's sheet to that name and to the faces it speaks with. A sheet
stays theirs where at least a quarter of the pages that show it are, so an angel soldier's page that
speaks once for Alice does not make every angel soldier look like her. A name also keeps a sheet that
makes up a good part of its own pages.

The framework keeps what it read in its cache and reads the maps again when a map file changes, so
the names follow the game's language. Maps the game keeps packed in its archive are not read.

A message without a name box may hold its speaker's name as its first row, such as 【ハンス】, as every
message of the untranslated game does and those a translation has not reached yet: the framework reads
it from there, shows it on the name label and leaves the row out of the text. Where a translation gives
an actor another name, such as Luka for ルカ, both are one speaker: the maps tell which actor a Japanese
name is, a companion by the affection written behind the name and the hero by his face.

<!-- nav -->
---

← [Patch](patch.md) · [All components](README.md) · [Toast](toast.md) →
<!-- /nav -->
