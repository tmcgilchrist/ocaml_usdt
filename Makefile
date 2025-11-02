.PHONY: all build test examples bench clean install uninstall

all: build

build:
	dune build

test:
	dune exec test/test_core.exe
	dune exec test/test_json.exe

examples:
	dune build examples

bench:
	dune build benchmark
	@echo "Running core probes benchmark..."
	dune exec --release benchmark/bench_core.exe -- -ascii -quota 2
	@echo ""
	@echo "Running JSON probes benchmark..."
	dune exec --release benchmark/bench_json.exe -- -ascii -quota 2

bench-save:
	@mkdir -p benchmark/results
	@echo "Running benchmarks and saving results..."
	dune exec --release benchmark/bench_core.exe -- -ascii -quota 5 > benchmark/results/core_$(shell uname -s)_$(shell date +%Y%m%d).txt
	dune exec --release benchmark/bench_json.exe -- -ascii -quota 5 > benchmark/results/json_$(shell uname -s)_$(shell date +%Y%m%d).txt
	@echo "Results saved to benchmark/results/"

clean:
	dune clean

install:
	dune install

uninstall:
	dune uninstall
