<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Your mod](README.md#your-mod)
<!-- /nav -->

# Loading

`Mod_Framework::Loading` runs the work your mod does once as the game starts, such as reading every
map or making a cache, on the title behind a thin bar at its bottom. The title's picture and music
come at once; its commands open once the bar is full. So neither the title with its menu nor the
game runs any of it, and the bar shows how far it is.

## Examples

### Work of the start

```ruby
module Map_Index
  @names = {}

  # Writes a line into the framework's log.
  def self.log(message)
    Mod_Framework.log("Map Index: #{message}")
  end

  # Reads the name of one map into the index.
  def self.read(id)
    map = load_data(format("Data/Map%03d.rvdata2", id))
    @names[id] = map.display_name
  end

  Mod_Framework::Run.on_start("Map Index", Map_Index) do
    ids = load_data("Data/MapInfos.rvdata2").keys.sort
    taken = Mod_Framework::Loading.add("Map Index", "maps", ids.size) { |index| Map_Index.read(ids[index]) }
    ids.each { |id| Map_Index.read(id) } unless taken
  end
end
```

- `Loading.add(owner, name, count) { |index| }` registers `count` units, countable things such as
  a map, a table or a picture; the block does the unit at `index`, from 0. Register before the
  title's first frame, in `Run.on_start` or as your mod loads.
- The bar shows the units done over the units of every mod, never a guess of the time left, and it
  never goes back. One collection after the last unit frees what the units left.
- Units run in 10 ms of each frame, every mod's work in turn its share and at least one unit, so a
  unit should take a few milliseconds; split larger work into more units. A unit over 50 ms is named
  in the log.
- `add` answers false without the framework's DLL and once the title's commands opened, such as for
  a mod loaded later: then do the work your own way, as above.
- A second `add` with the same owner and name replaces the first, such as for data read again at F12.

### A unit that waits for a thread

```ruby
Mod_Framework::Loading.add("Map Index", "map thread", 1) do
  Map_Index.thread_done? ? nil : Mod_Framework::Loading::WAIT
end
```

A unit whose block answers `Loading::WAIT` is asked again in the next frame, while the other mods'
units go on; since every mod's work gets its turn from the first frame, a thread started by the
first unit runs beside the others' units. One that waits longer than 30 seconds fails.

### What the player sees and the log tells

- The title's picture, music and version text and its fade in come as always; the commands, the
  Mods box and their frame wait. Keys, clicks, cancel and Numpad 0 do nothing meanwhile, and a key
  held as the commands open counts only once let go.
- Without work waiting the title shows no bar. A title shown again, after To Title or game over, has
  none; F12 shows it again for work the reset brings back.
- A unit that raises is logged with its owner and counts as done; the commands always open.
- The log (`Logs\Mod Framework <day>.log`, lines starting with `loading:`) names each owner's units,
  the frame the bar showed, the frames and seconds it took, each owner's time and slowest unit, and
  the presses ignored. A registration while the bar shows is logged as a defect of its owner.

<!-- nav -->
---

← [Pictures](pictures.md) · [All components](README.md) · [UI Additions](ui_additions.md) →
<!-- /nav -->
