# Contributing

Thanks for helping. You only edit files in `data/`. `README.md` is generated.

## Rules

1. Use official links only: the chip maker, the owner of the instruction set, or the maker of the board.
2. Link to documents. Never upload PDFs, because the maker usually owns the copyright.
3. Add a chip family, not every part number.
4. Open each link in a browser before you add it.
5. Leave out a link type you cannot find. Do not guess.

## Add a chip

1. Open the maker's file in `data/`, or copy an existing one for a new maker.
2. Add an entry to `chips`:

   ```json
   {
     "family": "ESP32-C3",
     "category": "iot",
     "core": "RISC-V",
     "links": {
       "product": "https://...",
       "datasheet": "https://...",
       "manual": "https://...",
       "architecture": "https://...",
       "schematic": "https://...",
       "errata": "https://..."
     }
   }
   ```

   Categories: `iot`, `secure`, `mcu`, `classic`, `logic`.

3. Run the scripts. They need `bash`, `jq` and `curl`. On macOS, `brew install jq` if `jq` is missing.

   ```bash
   scripts/validate-data.sh
   scripts/build-readme.sh
   scripts/check-links.sh
   ```

4. Open a pull request with the data file and the new `README.md`.

`check-links.sh` prints `BLOCKED` when a site refuses scripts. Check those links in a browser.
