# RINK A DINK - LEMON. 1993
#
#   make         build build/RinkADink.adf
#   make check   compare it (and every part) with the original
#   make clean

VASM     = vasmm68k_mot
VFLAGS   = -quiet -Fbin -devpac -Isrc
PYTHON   = python3
ORIGINAL = LEMON-RinkADink.adf
ADF      = build/RinkADink.adf

# programs that are packed, and the two that are not; "presents" is only data
PACKED   = logos plasma text zoom greets vector end title main point logodata
PDR      = $(PACKED:%=build/%.pdr) build/presents.pdr
PLAIN    = build/boot.bin build/loader.bin build/rootblock.bin

all: $(ADF)

build/%.bin: src/%.s src/hardware.i $(wildcard src/data/*.bin) | build
	$(VASM) $(VFLAGS) -o $@ $<

build/presents.bin: src/data/presents_anim.bin | build
	cp $< $@

build/%.pdr: build/%.bin tools/pdrpack.py $(wildcard src/hints/*.txt)
	$(PYTHON) tools/pdrpack.py pack $< $@ $(addprefix --hints ,$(wildcard src/hints/$*.txt))

$(ADF): src/disk.s $(PLAIN) $(PDR)
	$(VASM) $(VFLAGS) -I. -o $@ $<

build:
	mkdir -p build

check: $(ADF)
	cmp $(ADF) $(ORIGINAL)
	@echo "$(ADF) and $(ORIGINAL) are identical"

clean:
	rm -rf build

.PHONY: all check clean
.SECONDARY:
