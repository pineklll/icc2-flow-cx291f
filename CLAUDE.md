# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

Synopsys **IC Compiler II (ICC2)** implementation flow for `example1Sram` on
the HL055P 55 nm, 7-metal (M1–M6 + RDL) process. One SRAM macro
(`mem55lpw128d16sp`), one clock `Int_clk` (3 ns). The flow reads all
technology libraries, the netlist and the SDC from `/mnt/nfs_share/EE291F`.

Five scripts drive seven block snapshots stored in a shared NDM library
`nlib/example1Sram.nlib`:

| Script | Blocks created (in order) |
|---|---|
| `scripts_block/01_init_design.tcl` | `example1Sram_init_design` |
| `scripts_block/02_place_opt.tcl` | `example1Sram_place_opt` |
| `scripts_block/03_clock_opt_cts.tcl` | `example1Sram_clock_opt_cts`, `example1Sram_clock_opt_opto` |
| `scripts_block/04_route.tcl` | `example1Sram_route`, `example1Sram_route_opt` |
| `scripts_block/05_finish.tcl` | `example1Sram_chipfinish` |

Each script `open_lib ../nlib/example1Sram.nlib`, `copy_block` from the
previous block, runs its stage, `save_block -as <new block>`, `save_lib -all`,
and `exit`.

## Commands

Run from the lab directories; scripts source `common_setting.tcl` and the other
settings files by relative path, and `nlib_dir` is `../nlib` (shared).

```bash
cd lab2_floorplan && icc2_shell -f 01_init_design.tcl   # create nlib + init_design
cd ../lab3_place   && icc2_shell -f 02_place_opt.tcl
cd ../lab4_cts     && icc2_shell -f 03_clock_opt_cts.tcl
cd ../lab5_route   && icc2_shell -f 04_route.tcl
cd ../lab6_finish  && icc2_shell -f 05_finish.tcl
```

GUI: `cd lab2_floorplan && icc2_shell -gui`, then source the scripts.

`scripts_block/01_init_design.tcl` starts with `file delete -force
../nlib/example1Sram.nlib`; re-running it destroys the library and any blocks
built after `init_design`.

## Settings and MMMC

- `common_setting.tcl` — hard-coded paths (`workpath`, `sharepath`,
  `datadir`, NDM/TF/TLU+), design name, `dontuse_ref`, filler/tap/tie cell
  references, and the scenario sets per stage.
- `initialization_setting.tcl` — time unit, site symmetry, routing directions
  (M1/M3/M5 horizontal, M2/M4/M6 vertical), ignored layers M1–M6, message
  limits.
- `scenarios_setup.tcl` — creates `func_ss1p08v125c_rcworst` and
  `func_ff1p32vn40c_rcbest` (mode/corner/scenario, TLU+ parasitic tech, SDC
  from `$datadir/example1Sram.sdc`, RC scaling, operating conditions, timing
  derates, per-stage clock uncertainty and active setup/hold flags).
- `pns.tcl` — power plan: M1 std-cell rails, M4/M5/M6 mesh, macro-pin straps.

Per-stage clock uncertainty:

| Stage | setup | hold |
|---|---:|---:|
| place_opt | 0.45 | 0.05 |
| clock_opt_cts | 0.30 | 0.05 |
| clock_opt_opto | 0.28 | 0.05 |
| route / route_opt | 0.15 | 0.04 |

Signal routing is M2–M5; M6 is reserved for the power mesh.

## Verification

Reports are written to `reports/<step>/`:

- `02_place_opt.tcl`: `check_legality.rpt`, `report_qor.summary.rpt`,
  `report_timing.data.rpt`
- `03_clock_opt_cts.tcl`: `report_latency.rpt`, `report_qor.rpt`,
  `report_constraints.max_tran*.rpt`, scenario setup/hold timing reports
- `04_route.tcl`: `check_legality.rpt`, `report_qor.rpt`,
  `report_timing.<scenario>.data.rpt`, `report_timing.hold.<scenario>.data.rpt`,
  `report_constraints.max_{tran,cap}.<scenario>.rpt`; plus `check_lvs`
  (short/open) and `check_routes` in the log.
- `05_finish.tcl`: no `reports/` output; exports
  `data/<design>_chipfinish.gds.gz`, `.v.gz`, and `.lvs.v.gz`.

## Gotchas

- `nlib/` is not versioned (build artifact). Create it before running:
  `mkdir -p nlib` (the repo keeps only `nlib/.gitkeep`).
- `common_setting.tcl` contains absolute `/home/centos/EE291F/...` and
  `/mnt/nfs_share/EE291F/...` paths; adapt them for another machine.
- The `lab*/` directories contain relative symlinks to `scripts_block/`; if a
  Git checkout loses them, recreate them or copy the files.
- `01_init_design.tcl` writes `fp.def` into the working directory; the
  `read_def ./fp.def` line is commented out.
- `05_finish.tcl` writes GDS/netlists to `../data/` (created by the script,
  not versioned) and needs the cell GDS files plus
  `/mnt/sharefile/EE291F/tech/icc2gds.map`.
- `lab6_finish/` depends on `scenarios_setup.tcl`; it is symlinked alongside
  the other lab directories.
- `reference/example1Sram_new.sdc` differs from the NFS SDC and is not sourced
  by the flow; `scenarios_setup.tcl` uses `$datadir/example1Sram.sdc`.