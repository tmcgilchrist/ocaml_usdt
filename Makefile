.PHONY: all build test examples bench bench-quick bench-save clean install uninstall help

all: build

help:
	@echo "OCaml USDT Makefile Targets:"
	@echo ""
	@echo "  make build        - Build the library and all components"
	@echo "  make test         - Run test suite (test_core, test_json)"
	@echo "  make examples     - Build example programs"
	@echo ""
	@echo "Benchmarking:"
	@echo "  make bench        - Run all benchmarks (~2s each, ~20s total)"
	@echo "  make bench-quick  - Quick benchmark (comprehensive API comparison, ~10s)"
	@echo "  make bench-save   - Run all benchmarks and save results to benchmark/results/"
	@echo ""
	@echo "Maintenance:"
	@echo "  make clean        - Clean build artifacts"
	@echo "  make install      - Install the library via dune"
	@echo "  make uninstall    - Uninstall the library"
	@echo ""
	@echo "Benchmarks included:"
	@echo "  - bench_core              : Core API performance"
	@echo "  - bench_fast_vs_regular   : Fast API vs Regular API"
	@echo "  - bench_v1_vs_v2          : V1 vs V2 API comparison"
	@echo "  - bench_all_apis          : Comprehensive 4-API comparison"
	@echo "  - bench_json              : JSON serialization performance"

build:
	dune build

test:
	dune exec test/test_core.exe
	dune exec test/test_json.exe

examples:
	dune build examples

bench:
	dune build benchmark
	@echo "=== Running Core API Benchmark ==="
	dune exec --release benchmark/bench_core.exe -- -ascii -quota 2
	@echo ""
	@echo "=== Running Fast vs Regular API Benchmark ==="
	dune exec --release benchmark/bench_fast_vs_regular.exe -- -ascii -quota 2
	@echo ""
	@echo "=== Running V1 vs V2 API Benchmark ==="
	dune exec --release benchmark/bench_v1_vs_v2.exe -- -ascii -quota 2
	@echo ""
	@echo "=== Running Comprehensive API Comparison ==="
	dune exec --release benchmark/bench_all_apis.exe -- -ascii -quota 2
	@echo ""
	@echo "=== Running JSON Serialization Benchmark ==="
	dune exec --release benchmark/bench_json.exe -- -ascii -quota 2

bench-quick:
	dune build benchmark
	@echo "=== Quick Benchmark: All APIs Comparison ==="
	dune exec --release benchmark/bench_all_apis.exe -- -ascii -quota 1

bench-save:
	@mkdir -p benchmark/results
	@echo "Running benchmarks and saving results..."
	@DATE=$$(date +%Y%m%d_%H%M%S); \
	PLATFORM=$$(uname -s); \
	dune exec --release benchmark/bench_core.exe -- -ascii -quota 5 > benchmark/results/$${PLATFORM}_core_$${DATE}.txt; \
	dune exec --release benchmark/bench_fast_vs_regular.exe -- -ascii -quota 5 > benchmark/results/$${PLATFORM}_fast_vs_regular_$${DATE}.txt; \
	dune exec --release benchmark/bench_v1_vs_v2.exe -- -ascii -quota 5 > benchmark/results/$${PLATFORM}_v1_vs_v2_$${DATE}.txt; \
	dune exec --release benchmark/bench_all_apis.exe -- -ascii -quota 5 > benchmark/results/$${PLATFORM}_all_apis_$${DATE}.txt; \
	dune exec --release benchmark/bench_json.exe -- -ascii -quota 5 > benchmark/results/$${PLATFORM}_json_$${DATE}.txt
	@echo "Results saved to benchmark/results/"

clean:
	dune clean

install:
	dune install

uninstall:
	dune uninstall
