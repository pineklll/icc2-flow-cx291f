# IC Compiler II Flow — example1Sram

A Synopsys **IC Compiler II (ICC2)** implementation flow for `example1Sram`
on the HL055P 55 nm, 7-metal (M1–M6 + RDL) process. This is the ICC2
counterpart of a Cadence Innovus flow for the same design: one SRAM macro
(`mem55lpw128d16sp`), one clock `Int_clk` (3 ns period).

The flow is split into five scripts. Each script opens the shared NDM design
library `nlib/example1Sram.nlib`, copies the previous block, runs its stage,
and saves a new block:

| Script | `current_step` | Previous block | New block |
|---|---|---|---|
| `scripts_block/01_init_design.tcl` | `init_design` | — (creates lib) | `example1Sram_init_design` |
| `scripts_block/02_place_opt.tcl` | `place_opt` | `example1Sram_init_design` | `example1Sram_place_opt` |
| `scripts_block/03_clock_opt_cts.tcl` | `clock_opt_cts` | `example1Sram_place_opt` | `example1Sram_clock_opt_cts` |
| (same script, second half) | `clock_opt_opto` | `example1Sram_clock_opt_cts` | `example1Sram_clock_opt_opto` |
| `scripts_block/04_route.tcl` | `route` | `example1Sram_clock_opt_opto` | `example1Sram_route` |
| (same script, second half) | `route_opt` | `example1Sram_route` | `example1Sram_route_opt` |
| `lab6_finish/05_finish.tcl` | `chipfinish` | `example1Sram_route_opt` | `example1Sram_chipfinish` |

## Requirements

- Synopsys IC Compiler II with `icc2_shell` in `PATH`
  (developed with R-2020.09-SP5).
- The course library tree mounted at `/mnt/nfs_share/EE291F`:
  - technology file `tech/HL055P_7M6X1T4_RDL.tf`
  - NDM references `library/ndm/std/M31GPSC900HL055PR.ndm` (RVT),
    `library/ndm/std/M31GPSC900HL055PL.ndm` (LVT), and
    `library/ndm/mem/mem55lpw128d16sp.ndm`
  - netlist and SDC under `input/`, TLU+ under `library/tlup/`
  - for chipfinish: cell GDS under `library/gds/` and the layer map
    `/mnt/sharefile/EE291F/tech/icc2gds.map`
  - these paths are hard-coded in `scripts_block/common_setting.tcl`; adapt
    them for your environment.
- An ICC2 license.

## Layout

```
scripts_block/     shared flow scripts and settings
lab1_gui/          common_setting.tcl symlink (for GUI startup)
lab2_floorplan/    01_init_design.tcl symlink (+ settings, pns.tcl)
lab3_place/        02_place_opt.tcl symlink (+ settings, scenarios)
lab4_cts/          03_clock_opt_cts.tcl symlink (+ settings, scenarios)
lab5_route/        04_route.tcl symlink (+ settings, scenarios)
lab6_finish/       05_finish.tcl symlink (+ settings, scenarios)
nlib/              generated NDM design library (not versioned)
reports/           generated reports (not versioned)
data/              generated GDS/netlist exports (not versioned)
reference/         example1Sram_new.sdc — a local, unused copy of the SDC
```

The `lab*/` directories contain **relative symlinks** into `scripts_block/`
(and `common_setting.tcl`, `initialization_setting.tcl`,
`scenarios_setup.tcl`, `pns.tcl`). They exist because every script sources
those files by relative path; run each stage from its lab directory. If your
Git client does not preserve symlinks (e.g. some Windows setups), recreate
them manually or copy the files.

## Usage

All scripts use `set nlib_dir "../nlib"`, i.e. the shared library is
`<repo>/nlib/example1Sram.nlib` regardless of which lab directory you run from.

```bash
cd icc2-flow-cx291f
mkdir -p nlib

cd lab2_floorplan && icc2_shell -f 01_init_design.tcl   # creates nlib + init_design
cd ../lab3_place   && icc2_shell -f 02_place_opt.tcl
cd ../lab4_cts     && icc2_shell -f 03_clock_opt_cts.tcl # CTS + clock_opt_opto
cd ../lab5_route   && icc2_shell -f 04_route.tcl         # route + route_opt
cd ../lab6_finish  && icc2_shell -f 05_finish.tcl        # chipfinish + GDS/netlist export
```

For the GUI instead of batch:

```bash
cd lab2_floorplan
icc2_shell -gui            # then: source common_setting.tcl; source 01_init_design.tcl
```

### What each stage does

- **01_init_design.tcl**: `create_lib` from the `.tf` and two NDM references,
  `read_verilog` + `link_block`, create VDD/VSS, floorplan, pin placement,
  macro keepout/placement blockage, tap cells, and power planning via
  `pns.tcl` (M1 rails, M4/M5/M6 mesh, macro-pin straps). Saves the
  `init_design` block.
- **02_place_opt.tcl**: MMMC scenarios, `dont_use` cell selection, routing
  layers M2–M5, any-input/reg path groups, clock uncertainty 0.45/0.05,
  RC scaling, `place_opt`, tie cells, `check_legality`, QoR/timing reports
  under `reports/place_opt/`.
- **03_clock_opt_cts.tcl**: CTS inverter selection, NDR `2w2s` on M3–M6,
  `clock_opt -from build_clock -to route_clock`, uncertainty 0.3/0.05, then a
  second block `clock_opt_opto` with propagated clocks, reset false path,
  uncertainty 0.28/0.05, `clock_opt -from final_opto -to final_opto`, clock
  tree QoR reports.
- **04_route.tcl**: `route_auto` (route block), then a `route_opt` block with
  propagated clocks and uncertainty 0.15/0.04, `route_opt`, `check_legality`,
  QoR/setup/hold/DRV reports, `check_lvs` short/open, `check_routes`.
- **05_finish.tcl**: inserts decap and filler cells, runs `route_eco`,
  reconnects PG, adds VDD/VSS text labels on M6/TEXT_M6, saves the
  `chipfinish` block, and exports GDS (merged with the cell GDS), a
  post-layout Verilog netlist, and an LVS netlist to `data/`.

## MMMC scenarios

`scripts_block/scenarios_setup.tcl` builds two scenarios and sources the SDC
from the NFS input directory:

- `func_ss1p08v125c_rcworst` — setup and (from CTS onward) hold signoff
- `func_ff1p32vn40c_rcbest` — clock opt / route hold checks

Per-stage clock uncertainty used by the scripts:

| Stage | setup | hold |
|---|---:|---:|
| place_opt | 0.45 | 0.05 |
| clock_opt_cts | 0.30 | 0.05 |
| clock_opt_opto | 0.28 | 0.05 |
| route / route_opt | 0.15 | 0.04 |

Routing directions are set in `initialization_setting.tcl`:
M1/M3/M5 horizontal, M2/M4/M6 vertical; signal routing is restricted to
M2–M5 in place/route (M6 reserved for power).

## Notes

- `nlib/` is a **build artifact**: `01_init_design.tcl` creates or overwrites
  it (`create_lib`, preceded by `file delete -force`). It is not versioned;
  regenerate it (or copy a known-good library) before running the later
  stages.
- `reference/example1Sram_new.sdc` is a local copy that differs from the NFS
  SDC; the flow does **not** source it (`scenarios_setup.tcl` reads
  `$datadir/example1Sram.sdc`). Keep or delete it as you prefer.
- `01_init_design.tcl` also writes `fp.def` in the current directory
  (`write_def -cell_types macro ...`) and leaves an optional `read_def`
  commented out.
- `05_finish.tcl` writes `data/<design>_chipfinish.gds.gz`,
  `<design>_chipfinish.v.gz` and `<design>_chipfinish.lvs.v.gz`. The `data/`
  directory is created by the script and is not versioned.