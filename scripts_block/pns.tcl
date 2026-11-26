###power plan
### remove before create
remove_pg_patterns -all
remove_pg_strategies -all
remove_pg_strategy_via_rules -all
remove_pg_via_master_rules -all
remove_pg_regions -all
remove_routes -net_types {power ground} -ring -stripe -macro_pin_connect -lib_cell_pin_connect

###basic pattern
set macro_pgregions [get_pg_regions *]
#rail pattern
create_pg_std_cell_conn_pattern pattern_pg_rail -layers M1 -rail_width {@w} -parameters {w}
set_pg_strategy strategy_pg_rail -voltage_areas DEFAULT_VA -pattern "{name : pattern_pg_rail} {nets : VDD VSS} {parameters : 0.28}" -blockage {{pg_regions : $macro_pgregions} {placement_blockages : all}}
compile_pg -strategies {strategy_pg_rail} -tag pg_rail


#stripe
create_pg_wire_pattern pattern_wire_based_on_track -direction @d -layer @l -width @w -spacing @s -pitch @p -parameters  {d l w s p} -track_alignment track
create_pg_composite_pattern pattern_core_m5_mesh -nets {VDD VSS} -add_patterns {{{pattern : pattern_wire_based_on_track} {nets : {VDD VSS}} {parameters: {horizontal M5 6 1.5 30}} {offset : 0.1}}}
create_pg_composite_pattern pattern_core_m6_mesh  -nets {VDD VSS} -add_patterns {{{pattern : pattern_wire_based_on_track} {nets : {VDD VSS}} {parameters: {vertical M6 6 1.5 30}} {offset : 0.1}}}
create_pg_composite_pattern pattern_core_m4_mesh  -nets {VDD VSS} -add_patterns {{{pattern : pattern_wire_based_on_track} {nets : {VDD VSS}} {parameters: {vertical M4 1 1 10}} {offset : 0.1}}}

set_pg_strategy strategy_m4_pg_mesh -pattern "{name : pattern_core_m4_mesh} {nets: VDD VSS}" -voltage_areas DEFAULT_VA
set_pg_strategy strategy_m5_pg_mesh -pattern "{name : pattern_core_m5_mesh} {nets: VDD VSS}" -voltage_areas DEFAULT_VA
set_pg_strategy strategy_m6_pg_mesh -pattern "{name : pattern_core_m6_mesh} {nets: VDD VSS}" -voltage_areas DEFAULT_VA


set_pg_strategy_via_rule via_pg_core -via_rule { \
{{{strategies: strategy_m6_pg_mesh} {layers: M6}} {{strategies: strategy_m5_pg_mesh} {layers: M5}} {via_master: default}} \
{{{strategies: strategy_m5_pg_mesh} {layers: M5}} {{strategies: strategy_m4_pg_mesh} {layers: M4}} {via_master: default}} \
{{{existing: std_conn}}                           {{strategies: strategy_m4_pg_mesh} {layers: M4}} {via_master: default}} \
{{intersection: adjacent} {via_master: default}} \
}

compile_pg -strategies {strategy_m4_pg_mesh strategy_m5_pg_mesh strategy_m6_pg_mesh} -tag  pg_stripes -via_rule {via_pg_core}

#mem pg
set macros_col [get_flat_cells -filter "is_memory_cell==true"]
create_pg_macro_conn_pattern pattern_memory_pin -pin_conn_type scattered_pin -layers {M5 M6}
set_pg_strategy strap_top_pins -macros $macros_col -pattern {{pattern: pattern_memory_pin} {nets {VSS VDD}}}

set_pg_strategy_via_rule memory_pg_pin -via_rule { \
{{{strategies: strap_top_pins} {layers: M4}}    {{strategies: strategy_m5_pg_mesh} {layers: M5}} {via_master: default}} \
{{intersection: adjacent} {via_master:default}}
}

compile_pg -strategies {strap_top_pins} -tag macro_pins

