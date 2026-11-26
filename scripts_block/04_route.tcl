source -echo -verbose common_setting.tcl

###variables
set current_step "route"
set previous_step "clock_opt_opto"
set nlib_dir "../nlib"

###open database
open_lib ${nlib_dir}/${design}.nlib
copy_block -from_block ${design}_${previous_step} -to_block ${design}_${current_step} -force
open_block ${design}_${current_step}

###scenario setup
set scenario_list $routeopt_scenarios
source -echo -verbose initialization_setting.tcl
source -echo -verbose scenarios_setup.tcl

foreach scenario [get_attr [all_scenarios] name] {
        echo "Information: Setting propagated clock on scenario $scenario"
        current_scenario $scenario
        set_propagated_clock [get_clocks -filter "is_virtual==false"]
        set_clock_uncertainty -setup 0.15 [all_clocks]
        set_clock_uncertainty -hold 0.04 [all_clocks]
}


###routing layer
set_ignored_layers -min_routing_layer M2 -max_routing_layer M5

####lib cell selection 
set_attribute [get_lib_cells $dontuse_ref] dont_use true
set_dont_touch [get_lib_cells */TIE0X4CR9] false
set_dont_touch [get_lib_cells */TIE1X4CR9] false
set_attribute [get_lib_cells */TIE0X4CR9] dont_use false
set_attribute [get_lib_cells */TIE1X4CR9] dont_use false
set_attribute [get_lib_cells */ANTENNAX2AR9] dont_use false

###route app options
#global route
set_app_options -name route.global.timing_driven -value "true"
set_app_options -name route.global.effort_level -value "high"
set_app_options -name route.global.timing_driven_effort_level -value "high"
#track assignment
set_app_options -name route.track.crosstalk_driven -value "true"
set_app_options -name route.track.timing_driven -value "true"
#detail route
set_app_options -name route.detail.antenna -value "true"
set_app_options -name route.detail.antenna_fixing_preference -value "use_diodes"
set_app_options -name route.detail.diode_libcell_names -value "*/ANTENNAX2AR9"
set_app_options -name route.detail.timing_driven -value "true"
set_app_options -name route.detail.save_after_iterations -value "2"
#use arnoldi delay calculatlion
set_app_options -name time.delay_calculation_arnoldi -value "true"
set_app_options -name time.arnoldi_routed_nets -value "false"
##crpr
set_app_options -name time.remove_clock_reconvergence_pessimism  -value "true"
set_app_options -name time.clock_reconvergence_pessimism -value normal
###si
set_app_options -name time.si_enable_analysis -value "true"

###path group
set mem [get_flat_cells -filter "is_memory_cell==true"]
group_path -name in2reg -from [all_inputs] -to [all_registers]
group_path -name reg2out -from [all_registers] -to [all_outputs]
group_path -name in2out -from [all_inputs] -to [all_outputs]
group_path -name reg2reg -from [all_registers] -to [all_registers]
group_path -name reg2mem -from [all_registers] -to $mem
group_path -name mem2reg -from $mem -to [all_registers]

###rc scale
set_extraction_options \
        -corners ss1p08v125c_rcworst \
        -late_cap_scale 1.05 \
        -early_cap_scale 1.05 \
        -late_res_scale 1.05 \
        -early_res_scale 1.05
set_extraction_options \
        -corners ff1p32vn40c_rcbest \
        -late_cap_scale 1 \
        -early_cap_scale 1 \
        -late_res_scale 1 \
        -early_res_scale 1

###run route cmd
route_auto

###connect pg
connect_pg_net -all_blocks -automatic

###save
save_block -as ${design}_${current_step}
save_lib -all

###post_route
###variables
set current_step "route_opt"
set previous_step "route"
set nlib_dir "../nlib"

###options
set_app_options -name opt.common.user_instance_name_prefix -value "ROPT_"


###set uncertainty
foreach scenario [get_attr [all_scenarios] name] {
        echo "Information: Setting propagated clock on scenario $scenario"
        current_scenario $scenario
        set_propagated_clock [get_clocks -filter "is_virtual==false"]
        set_clock_uncertainty -setup 0.15 [all_clocks]
        set_clock_uncertainty -hold 0.04 [all_clocks]

}



###run route_opt
route_opt
##you can turn on the target you needed, then execute route_opt incremental
#set_app_options -name route_opt.flow.enable_power -value "true"
#set_app_options -name route_opt.flow.enable_ccd -value "false"
#set_app_options -name route_opt.flow.enable_ccd_clock_drc_fixing -value "auto"
#set_app_options -name route_opt.flow.enable_clock_power_recovery -value "auto"
#route_opt

###report
set reports_dir "../reports/${current_step}"
file mkdir $reports_dir
check_legality -verbose
check_legality -verbose > ${reports_dir}/check_legality.rpt
report_qor -summary -significant_digits 4
report_qor -summary -significant_digits 4 > ${reports_dir}/report_qor.rpt
foreach_in_col scenario [all_scenarios] {
        set sce_name [get_attr $scenario name]
        report_timing -scenarios ${sce_name}  -nosplit -transition_time -capacitance -input_pins -nets -derate -delay_type max  -significant_digits 4 -nworst 1 -physical -max_paths 100 > ${reports_dir}/report_timing.${sce_name}.data.rpt
        report_timing -scenarios ${sce_name}  -nosplit -transition_time -capacitance -input_pins -nets -derate -delay_type min  -significant_digits 4 -nworst 1 -physical -max_paths 100 > ${reports_dir}/report_timing.hold.${sce_name}.data.rpt
        report_constraints -scenarios $sce_name -max_transition -all_violators -significant_digits 4 -verbose > ${reports_dir}/report_constraints.max_tran.${sce_name}.rpt
        report_constraints -scenarios $sce_name -max_capacitance -all_violators -significant_digits 4 -verbose > ${reports_dir}/report_constraints.max_cap.${sce_name}.rpt
}

###check short
check_lvs -checks {short} -max_errors 1000 -open_reporting detailed

###check open
check_lvs -checks {open} -max_errors 1000 -open_reporting detailed


###check drc
check_routes -check_from_user_shapes true -check_from_frozen_shapes true 

###save
save_block -as ${design}_${current_step}
save_lib -all

exit