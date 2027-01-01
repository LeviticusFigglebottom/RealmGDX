#!/bin/bash
# Plots with a cause (SIM_CONTRACT 20.22): in one vast realm a lord plots for a wrong of his own. Builds and runs tests/plot_causes_test.cpp.
#   bash tests/plot_causes.sh             the test (60 worlds; about two minutes on two cores)
#   bash tests/plot_causes.sh --plant     planted fault: every lord forgets his own wrongs every midnight; must FAIL
#   bash tests/plot_causes.sh --survey    one line a world: the plot a newcomer finds, who is wronged and by what
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" plot_causes_test >/dev/null || { echo "plot_causes: build FAILED"; exit 1; }
./build/linux/plot_causes_test "$@"
