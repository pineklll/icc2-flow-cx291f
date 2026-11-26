##initialization settings for icc2
set_user_units -type time -value 1ns

set_attribute [get_site_defs unit] symmetry Y
set_attribute [get_site_defs unit] is_default true

set_attribute [get_layers {M1 M3 M5 T4M2} ] routing_direction horizontal
set_attribute [get_layers {M2 M4 M6}] routing_direction vertical
get_attribute [get_layers M?] routing_direction

set_ignored_layers -min_routing_layer M1 -max_routing_layer M6
set_message_info -id LGL-003 -limit 10
set_host_options -max_cores 4
