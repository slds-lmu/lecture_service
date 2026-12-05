# Build targets of one chapter folder, included by its Makefile (`include ../quarto.mk`).
# Synced from lecture_service (exercises-template/, see README.md); don't edit it here.

.PHONY: all solhtml solpdf exhtml expdf clean copy-all notebooks

# The targets share ../.quarto (deleted by clean) and must run in the given order.
.NOTPARALLEL:

SHEETS := $(wildcard *.qmd)
NOTEBOOKS := $(wildcard sol_*.ipynb)
JUPYTER ?= jupyter

# the committed outputs: <sheet>.html, <sheet>_ex.pdf, <sheet>_all.pdf
all: expdf solhtml solpdf clean copy-all

# every loop stops at the first failed render (|| exit 1), so make reports it;
# compact-html.ts then makes the HTML ~40% smaller (comments in the script)
solhtml:
	for file in $(SHEETS); do \
		quarto render $$file --profile=solution --to html || exit 1; \
	done
	quarto run ../_quarto/compact-html.ts $(SHEETS:.qmd=.html)

solpdf:
	for file in $(SHEETS); do \
		quarto render $$file --profile=solution --to pdf --output "$${file%.qmd}_all.pdf" || exit 1; \
	done

# exercise-only HTML (not committed, not part of all): make exhtml
exhtml:
	for file in $(SHEETS); do \
		quarto render $$file --to html --output "$${file%.qmd}_ex.html" || exit 1; \
	done
	quarto run ../_quarto/compact-html.ts $(SHEETS:.qmd=_ex.html)

expdf:
	for file in $(SHEETS); do \
		quarto render $$file --to pdf --output "$${file%.qmd}_ex.pdf" || exit 1; \
	done

clean:
	rm -rf *_files
	rm -rf *preview.html
	rm -rf *out.ipynb
	rm -rf ../.quarto
	rm -rf *.rmarkdown

# only the PDFs of the sheets in this folder
copy-all:
	mkdir -p ../../exercises-pdf
	cp $(SHEETS:.qmd=_ex.pdf) $(SHEETS:.qmd=_all.pdf) ../../exercises-pdf/

# run the solution notebooks top to bottom and save them with their outputs, the figures
# as compact 256-color PNGs (_quarto/compact_png.py; README.md#notebooks); needs Jupyter
# with the kernels they declare, and Pillow
notebooks:
	for nb in $(NOTEBOOKS); do \
		$(JUPYTER) nbconvert --to notebook --execute --inplace --config ../_quarto/compact_png.py $$nb || exit 1; \
	done

# one solution HTML for a quick check, e.g. make classification_1, then clean up
# (terminal rule: only for names with a .qmd file, so a typo is an error)
%:: %.qmd
	quarto render $< --profile=solution --to html
	"$(MAKE)" clean
