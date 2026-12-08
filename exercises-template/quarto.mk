# Build targets of one chapter folder, included by its Makefile (`include ../quarto.mk`).
# Synced from lecture_service (exercises-template/, see README.md); don't edit it here.

.PHONY: all solhtml solpdf expdf clean move-pdf notebooks

# The targets share ../.quarto (deleted by clean) and must run in the given order.
.NOTPARALLEL:

SHEETS := $(wildcard *.qmd)
# not the sol_*.out.ipynb that an interrupted render leaves behind (clean deletes them)
NOTEBOOKS := $(sort $(filter-out %.out.ipynb,$(wildcard sol_*.ipynb)))
JUPYTER ?= jupyter

# the committed outputs: <sheet>.html next to the sheet, <sheet>_ex.pdf in exercises-pdf/
all: expdf solhtml clean move-pdf

# every loop stops at the first failed render (|| exit 1), so make reports it;
# compact-html.ts then makes the HTML ~40% smaller (comments in the script)
solhtml:
	for file in $(SHEETS); do \
		quarto render $$file --profile=solution --to html || exit 1; \
	done
	quarto run ../_quarto/compact-html.ts $(SHEETS:.qmd=.html)

# PDF with solutions: on demand and for make check, not committed (git ignores it); the
# HTML prints the same with its print options
solpdf:
	for file in $(SHEETS); do \
		quarto render $$file --profile=solution --to pdf --output "$${file%.qmd}_all.pdf" || exit 1; \
	done

# --profile=exercise: without solutions, whatever profile the environment sets
expdf:
	for file in $(SHEETS); do \
		quarto render $$file --profile=exercise --to pdf --output "$${file%.qmd}_ex.pdf" || exit 1; \
	done

# (<sheet>.tex, .log, .aux: left behind by a failed PDF render)
clean:
	rm -rf *_files
	rm -rf *-preview.html
	rm -rf *.out.ipynb
	rm -rf ../.quarto
	rm -rf *.rmarkdown
	rm -f $(SHEETS:.qmd=.tex) $(SHEETS:.qmd=.log) $(SHEETS:.qmd=.aux)

# moves the exercise PDFs of the sheets in this folder to exercises-pdf/ in the lecture root,
# where they are committed and the course website links them (none in a folder without sheets)
move-pdf:
	mkdir -p ../../exercises-pdf
	$(if $(SHEETS),mv -f $(SHEETS:.qmd=_ex.pdf) ../../exercises-pdf/)

# run the solution notebooks top to bottom and save them with their outputs, the figures
# as compact 256-color PNGs (_quarto/compact_png.py; README.md#running-the-notebooks); needs Jupyter
# with the kernels they declare, and Pillow.
# A kernel that waits for input would make nbconvert wait forever: TORCH_INSTALL=0 stops the
# R package torch (loaded by mlr3verse) from asking whether to download libtorch, and a cell
# that runs longer than 30 minutes (timeout, in seconds) stops with an error.
# One BLAS/OpenMP thread unless set (e.g. make notebooks OMP_NUM_THREADS=4): the exercise data
# are small, and multithreaded BLAS on small matrices made notebooks many times slower (one
# logistic regression: 1.3 s with 1 thread, 45 s with 8); parallel code uses processes
# (n_jobs, future), which this doesn't limit.
notebooks:
	for nb in $(NOTEBOOKS); do \
		TORCH_INSTALL=0 OMP_NUM_THREADS=$${OMP_NUM_THREADS:-1} \
			OPENBLAS_NUM_THREADS=$${OPENBLAS_NUM_THREADS:-1} MKL_NUM_THREADS=$${MKL_NUM_THREADS:-1} \
			$(JUPYTER) nbconvert --to notebook --execute --inplace \
			--ExecutePreprocessor.timeout=1800 --config ../_quarto/compact_png.py $$nb || exit 1; \
	done

# one solution HTML for a quick check, e.g. make classification_1: the same file as
# make solhtml writes (compacted), then clean up
# (terminal rule: only for names with a .qmd file, so a typo is an error)
%:: %.qmd
	quarto render $< --profile=solution --to html
	quarto run ../_quarto/compact-html.ts $*.html
	"$(MAKE)" clean
