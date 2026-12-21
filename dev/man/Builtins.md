# Vision Engine Loadable Builtins

The Vision Engine uses three loadable builtins to bash to optimize frame composition and rendering. They are listed below with simple rationale of why they exist.

Builtins are initialized in the repository by running `make builtins` at the top level.

## blit
noun

1. A logical operation in which a block of data is rapidly moved or copied in memory, most commonly used to animate two-dimensional graphics.

`blit` allows native blitting of sprites onto the underlying frame being drawn. This optimization cuts out multiple high-effort bash loops to apply each cell of every sprite to the current frame array.

## cparr

One of the most time-consuming parts of the bash rendering loop is initializing the next frame array from the currently saved base frame. The goal of `cparr` is simple: copy the array within bash itself.

Because we don't need shell parsing and word splitting, `cparr` is able to load into bash and quickly duplicate the memory of the current base frame. This cuts down on all the overhead caused by bash, leading to a large performance boost.

`cparr` also comes in handy when saving a new default frame, or for any other costly array copy the engine needs to create.

## printa

Engine frames are compiled from a `LINESxCOLUMNS` length indexed array of cells. Simply, the frame is printed to the screen like so:

```bash
tput home # go to (0,0)
printf '%s' "${GS_FRAME_CELLS[*]}"
```

Raw sprite files, when generated, prevent redundant ANSI sequences. However, when sprites are cached, `__gs_sprite_parser get-cell` populates every cell with its relevant ANSI prefix (and, if the cell had a reset, a reset suffix.) Because of this, sprite cells can be drawn on previously populated sprite cell backgrounds without bleeding color onto the next cell or missing color they should have.

The issue here is that this "de-compression" of sprite data takes up a lot of space. To "re-compress" the frame, `printa` is available as an optional bulitin.

`printa` not only prints the array to the screen, but optimizes out redundant ANSI escapes in the frame. If `printa` is not enabled/available, the frame is just printed in its decompressed state.

