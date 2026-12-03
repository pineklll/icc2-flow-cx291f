###load setting
source -echo -verbose common_setting.tcl

###variables
set current_step "clock_opt_cts"
set previous_step "place_opt"
set nlib_dir "../nlib"

###open database
open_lib ${nlib_dir}/${design}.nlib
copy_block -from_block ${design}_${previous_step} -to_block ${design}_${current_step} -force
open_block ${design}_${current_step}

report_clocks

###scenario setup
set scenario_list $cts_scenarios
source -echo -verbose initialization_setting.tcl
source -echo -verbose scenarios_setup.tcl
current_scenario func_ss1p08v125c_rcworst
report_scenarios

###set routing layer
set_ignored_layers -min_routing_layer M3 -max_routing_layer M6

###lib cell purpose
set cts_inv_cells "*/CLKINVX6AR9 */CLKINVX8AR9 */CLKINVX12AR9"

set_dont_touch [get_lib_cells $cts_inv_cells] false
set_attr [get_lib_cells $cts_inv_cells] dont_use false
set_lib_cell_purpose -exclude cts [get_lib_cells */*]
set_lib_cell_purpose -include cts $cts_inv_cells

###clock tree options
set all_master_clocks [get_clocks -filter "is_virtual==false&&is_generated==false"]
set all_real_clocks [get_clocks -filter "is_virtual==false"]
remove_clock_tree_options -all -target_skew -target_latency
set_clock_tree_options -clocks [get_clocks $all_master_clocks] -target_skew 0.02
set_clock_tree_options -clocks [get_clocks $all_master_clocks] -target_latency 0.2

###CTS NDR
create_routing_rule ndr_2w2s -default_reference_rule -multiplier_width 2 -multiplier_spacing 2
set_clock_routing_rules -min_routing_layer M3 -max_routing_layer M6 -clocks $all_master_clocks -rules ndr_2w2s


###CTS option
set_app_options -name cts.optimize.enable_local_skew -value "true"
set_app_options -name cts.compile.enable_local_skew -value "true"
set_app_options -name cts.compile.enable_global_route -value "true"
set_app_options -name clock_opt.flow.enable_ccd -value "false"
set_app_options -name cts.common.user_instance_name_prefix -value "CTS_"
set_app_options -name cts.common.max_fanout -value 12
set_app_options -name clock_opt.flow.skip_placement -value "true"
set_app_options -name route.common.enable_multi_thread -value "true"
#use arnoldi delay calculatlion
set_app_options -name time.delay_calculation_arnoldi -value "true"
set_app_options -name time.arnoldi_routed_nets -value "false"
#crpr
set_app_options -name time.remove_clock_reconvergence_pessimism  -value "true"
set_app_options -name time.clock_reconvergence_pessimism -value normal
#si
set_app_options -name time.si_enable_analysis -value "true"


###path group
set mem [get_flat_cells -filter "is_memory_cell==true"]
group_path -name in2reg -from [all_inputs] -to [all_registers]
group_path -name reg2out -from [all_registers] -to [all_outputs]
group_path -name in2out -from [all_inputs] -to [all_outputs]
group_path -name reg2reg -from [all_registers] -to [all_registers]
group_path -name reg2mem -from [all_registers] -to $mem
group_path -name mem2reg -from $mem -to [all_registers]

###CTS DRV & uncertainty
set_max_transition -corners [current_corner] -clock_path 0.05 $all_real_clocks
set_clock_uncertainty -setup 0.3 [all_clocks]
set_clock_uncertainty -hold 0.05 [all_clocks]

###rc scaling_factor
set_extraction_options \
	-corners ss1p08v125c_rcworst \
	-late_vr_horizontal_cap_scale 1.05 \
	-early_vr_horizontal_cap_scale 1.05 \
	-late_vr_vertical_cap_scale 1.05 \
	-early_vr_vertical_cap_scale 1.05 \
	-late_vr_horizontal_res_scale 1.05 \
	-early_vr_horizontal_res_scale 1.05 \
	-late_vr_vertical_res_scale 1.05 \
	-early_vr_vertical_res_scale 1.05 \
	-late_cap_scale 1.05 \
	-early_cap_scale 1.05 \
	-late_res_scale 1.05 \
	-early_res_scale 1.05

remove_ideal_network -all

###run CTS cmd
clock_opt -from build_clock -to route_clock

###connect pg
connect_pg_net -all_blocks -automatic

set_dont_touch [get_lib_cells $cts_inv_cells] false
set_attr [get_lib_cells $cts_inv_cells] dont_use false


###save data
save_block -as ${design}_${current_step}
save_lib -all

###report 
file mkdir ../reports/${current_step}
report_clock_qor -type latency -significant_digits 4
report_clock_qor -type latency -significant_digits 4 > ../reports/${current_step}/report_latency.rpt
report_qor -summary -significant_digits 4
report_qor -summary -significant_digits 4 > ../reports/${current_step}/report_qor.rpt
report_constraints -max_transition -all_violators -significant_digits 4 -verbose > ../reports/${current_step}/report_constraints.max_tran.rpt

###post_cts
set current_step "clock_opt_opto"
set previous_step "clock_opt_cts"
set_attribute [get_lib_cells $dontuse_ref] dont_use true

set scenario_list $clockopt_scenarios
source -echo -verbose scenarios_setup.tcl

foreach scenario [get_attr [all_scenarios] name] {
        echo "Information: Setting propagated clock on scenario $scenario"
        current_scenario $scenario
        set_propagated_clock [get_clocks -filter "is_virtual==false"]
	set_false_path -from [get_ports resetn]
	set_clock_uncertainty -setup 0.28 [all_clocks]
	set_clock_uncertainty -hold 0.05 [all_clocks]
	 
}
compute_clock_latency
clock_opt -from final_opto -to final_opto

###connect pg
connect_pg_net -all_blocks -automatic

###save
save_block -as ${design}_${current_step}
save_lib -all

###report
set reports_dir "../reports/${current_step}"
file mkdir $reports_dir
report_qor -summary -significant_digits 4 > ${reports_dir}/report_qor.rpt
foreach_in_col scenario [all_scenarios] {
        set sce_name [get_attr $scenario name]
        report_timing -scenarios ${sce_name}  -nosplit -transition_time -capacitance -input_pins -nets -derate -delay_type max -voltage -significant_digits 4 -nworst 1 -physical -max_paths 100 > ${reports_dir}/report_timing.${sce_name}.data.rpt
        report_timing -scenarios ${sce_name}  -nosplit -transition_time -capacitance -input_pins -nets -derate -delay_type min -voltage -significant_digits 4 -nworst 1 -physical -max_paths 100 > ${reports_dir}/report_timing.hold.${sce_name}.data.rpt
        report_constraints -scenarios $sce_name -max_transition -all_violators -significant_digits 4 -verbose > ../reports/${current_step}/report_constraints.max_tran.${sce_name}.rpt
        report_constraints -scenarios $sce_name -max_capacitance -all_violators -significant_digits 4 -verbose > ../reports/${current_step}/report_constraints.max_cap.${sce_name}.rpt
}

exit
