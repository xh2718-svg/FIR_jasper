# JasperGold FPV: datapath port connectivity only.
clear -all
set ROOT [file normalize [file join [file dirname [info script]] ../..]]
set DESIGN_PATH [file join $ROOT designs]
set PROP_PATH [file join $ROOT properties]

# Keep child RTL for hierarchical pin references. Load only the datapath checker.
analyze -sv12 \
  $DESIGN_PATH/fifo.v $DESIGN_PATH/imem.v $DESIGN_PATH/cmem.v \
  $DESIGN_PATH/fx2fp.v $DESIGN_PATH/alu.v $DESIGN_PATH/datapath.v
analyze -sv12 $PROP_PATH/v_datapath.sva
elaborate -top datapath -bbox_mul 64

# Clock and reset pins are themselves checked. Leave their values free.
clock -none
reset -none
get_design_info
prove -all
report
