# WLED Letters

A grandMA3 plugin that builds **one Group per character** for a WLED LED matrix, so you can "type" letters and numbers on the matrix by selecting groups.

Built for an **8 × 32** WLED matrix with **5 × 8** characters. Matrix size, wiring and layout can all be changed in the settings popup.

## What it creates

The default setup gives five character positions ("slots") across the 32-pixel width. Each slot is 5 px wide with a 1 px gap.

| Slot | Columns | Groups | Names |
|---|---|---|---|
| 1 | 0–4 | 501–542 | `S1 A`, `S1 B` … |
| 2 | 6–10 | 601–642 | `S2 A` … |
| 3 | 12–16 | 701–742 | `S3 A` … |
| 4 | 18–22 | 801–842 | `S4 A` … |
| 5 | 24–28 | 901–942 | `S5 A` … |

Within a slot the characters are numbered in this order: A = 01 … Z = 26, `0`–`9` = 27–36, then `! ? - . + :`.
Example: slot 3 "L" = Group 712.

Group 500 (`Matrix ALL`) selects the whole matrix.

The whole run is a single undo step, so `Oops` reverts it.

## Requirements

- grandMA3 v1.6 or newer (it uses the `MessageBox` popup with inputs).
- The WLED matrix patched as **one single-pixel fixture per LED**, with **consecutive Fixture IDs in data order**. WLED is driven from the console over Art-Net or sACN.

## Install

1. Copy `WLEDLetters.lua` and `WLEDLetters.xml` to `gma3_library/datapools/plugins/` on a USB stick or in the show folder.
2. In the Plugins pool, import **WLED Letters** into an empty slot.
3. Run it. The System Monitor shows `WLED Letters vX.Y.Z starting`.

> **Updating:** grandMA3 copies the Lua into the show file when you import it. After replacing the files, **delete the plugin from the pool and import it again**, or the console keeps running the old version.

## Settings popup

The popup opens every time the plugin runs. Your last-used values are saved in UserVars (`WLEDLtr_*`).

| Setting | Default | Notes |
|---|---|---|
| Width / Height | 32 / 8 | Matrix size in pixels |
| First Pixel ID | 1001 | Fixture ID of LED #0, the first pixel in the data chain |
| ID Step | 1 | FID increment per LED |
| First LED Corner | TL | Where LED #0 is: TL / TR / BL / BR |
| Wiring Direction | rows | `rows` for horizontal, `cols` for vertical |
| Zig-zag | off | Every other column or row runs backwards |
| Select By | Fixture | Or `Channel` if the pixels are patched with CIDs |
| Slot Columns | 0,6,12,18,24 | Left column of each character position (0-based) |
| Top Row | 0 | Top row of the characters |
| Scale | 1 | 2 = 10×16 characters, etc. |
| First Group | 501 | Group number of slot 1 "A" |
| Group Step per Slot | 100 | Must be ≥ the number of characters |
| Characters | `A–Z 0–9 ! ? - . + :` | Lowercase is converted to uppercase; unsupported characters are skipped and listed |
| Name Prefix | `S%d ` | `%d` = slot number |
| Store whole-matrix group | on | Stored at First Group − 1 |
| Print preview | on | ASCII preview of each glyph in the System Monitor |

### WLED 2D Matrix vs 1D Strip

**If WLED is set up as a 2D Matrix** (Config → 2D Configuration), WLED remaps incoming Art-Net/sACN data itself. It expects plain rows starting at the top-left, whatever the physical wiring is. Use the defaults: **TL / rows / zig-zag off**. The letters will also look correct on a 32-wide fixture sheet in MA.

**If WLED is set to 1D Strip,** the data goes to the LEDs in wiring order. Set **First LED Corner**, **Wiring Direction** and **Zig-zag** to match the physical panel. Most 8×32 flex panels are TL / cols / zig-zag on.

## Troubleshooting

- **Nothing happens / no popup:** the show is probably still running an older import. Delete the plugin and import it again, then check the System Monitor for the version line.
- **Error popup:** the plugin shows the Lua error and also prints it to the System Monitor. Please open an issue with that text and your console version (`Version` on the command line).

## License

MIT. See [LICENSE](LICENSE).
