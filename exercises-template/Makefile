# Targets for all exercise sheets of the lecture; run them in exercises/.
# Synced from lecture_service (exercises-template/, see README.md); don't edit it here.
# The targets of a single chapter are in quarto.mk (e.g. make -C trees all).

.PHONY: help all new-sheet deps check update

# chapter folders: those whose Makefile includes quarto.mk (not data/, *-tex/, ...)
CHAPTERS := $(patsubst %/Makefile,%,$(shell grep -l 'quarto\.mk' */Makefile 2> /dev/null))

# GitHub repo and default branch of the lecture, for the notebook links of a new sheet
REPO = $(or $(shell basename -s .git "$$(git remote get-url origin 2> /dev/null)"),$(notdir $(abspath ..)))
BRANCH = $(or $(shell git symbolic-ref --short refs/remotes/origin/HEAD 2> /dev/null | cut -d/ -f2-),main)

help:
	@echo "Targets for all exercise sheets (run in exercises/):"
	@echo "  all        build the committed outputs of every chapter, one after the other"
	@echo "             (in a single chapter: make -C <chapter> all, see quarto.mk)"
	@echo "  new-sheet  create a sheet and its notebooks from _quarto/example/:"
	@echo "             make new-sheet chapter=<chapter> sheet=<sheet>"
	@echo "  deps       install the missing R packages the sheets need to render"
	@echo "  check      render check as in CI: [chapters=\"<chapter> ...\"], default all chapters"
	@echo "  update     update the shared files from lecture_service: [branch=main]"
	@echo "See README.md for the rules and details."

# one chapter after the other: they share ../.quarto, which clean deletes
all:
	@for dir in $(CHAPTERS); do \
		echo "== $$dir"; \
		"$(MAKE)" -C "$$dir" all || exit 1; \
	done

# copies the example sheet and its notebooks, with the names of the new sheet filled in
new-sheet:
	@if [ -z "$(chapter)" ] || [ -z "$(sheet)" ]; then \
		echo "usage: make new-sheet chapter=<chapter> sheet=<sheet>"; exit 1; \
	fi
	@for file in $(sheet).qmd sol_$(sheet)_R.ipynb sol_$(sheet)_py.ipynb; do \
		if [ -e "$(chapter)/$$file" ]; then echo "$(chapter)/$$file exists already, nothing was created"; exit 1; fi; \
	done
	mkdir -p "$(chapter)"
	[ -e "$(chapter)/Makefile" ] || echo "include ../quarto.mk" > "$(chapter)/Makefile"
	@grep -q 'quarto\.mk' "$(chapter)/Makefile" || echo "warning: $(chapter)/Makefile doesn't include ../quarto.mk, so make can't build the sheet there"
	sed -e 's|lecture_example/blob/main/exercises/example/|$(REPO)/blob/$(BRANCH)/exercises/$(chapter)/|' \
		-e 's|sol_example_|sol_$(sheet)_|g' _quarto/example/example.qmd > "$(chapter)/$(sheet).qmd"
	cp _quarto/example/sol_example_R.ipynb "$(chapter)/sol_$(sheet)_R.ipynb"
	cp _quarto/example/sol_example_py.ipynb "$(chapter)/sol_$(sheet)_py.ipynb"

deps:
	Rscript _quarto/deps.R

# Renders the outputs of the given chapters (default: all) and fails if a render fails or an
# exercise PDF contains "Solution", i.e. solution text outside a ::: {.sol} block.
check:
	@command -v pdftotext > /dev/null || { echo "make check needs pdftotext (poppler)"; exit 1; }
	@for dir in $(or $(filter $(CHAPTERS),$(chapters)),$(CHAPTERS)); do \
		echo "== $$dir"; \
		"$(MAKE)" -C "$$dir" expdf solhtml solpdf clean || exit 1; \
		for pdf in "$$dir"/*_ex.pdf; do \
			if pdftotext "$$pdf" - | grep -q "Solution"; then \
				echo "FAILED: $$pdf contains \"Solution\": solution text outside a ::: {.sol} block?"; exit 1; \
			fi; \
		done; \
	done

update:
	cd .. && bash exercises/_quarto/update-exercises.sh $(branch)
