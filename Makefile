.DEFAULT_GOAL := all

BOOK_INPUTS := $(filter-out crystal2-cover.tex,$(wildcard *.tex)) \
	$(filter-out cover.pdf front_cover.pdf blank.pdf crystal2.pdf crystal2_wcover.pdf,$(wildcard *.pdf)) \
	$(filter-out crystal2_cover.png,$(wildcard *.png *.jpg *.jpeg *.eps))
COVER_FILES := crystal2-cover.tex front_cover.pdf

.PHONY: all
all: crystal2.pdf crystal2_wcover.pdf cover.pdf

# Export the layered artwork with GIMP 2.10's Script-Fu PDF exporter.
# Merge the visible layers in memory to preserve the XCF's rendered lettering.
front_cover.pdf cover.pdf: %.pdf: %.xcf Makefile
	@set -eu; \
	build_dir=$$(mktemp -d "$$PWD/.cover-build.XXXXXX"); \
	trap 'rm -rf -- "$$build_dir"' EXIT; \
	GIMP2_DIRECTORY="$$build_dir/gimp" COVER_XCF="$$PWD/$<" COVER_PDF="$$build_dir/$@" \
	  gimp-console --new-instance --no-interface --console-messages \
	  --batch-interpreter=plug-in-script-fu-eval \
	  --batch "$$(printf '%s\n' \
	    '(let* ((source (getenv "COVER_XCF"))' \
	    '       (output (getenv "COVER_PDF"))' \
	    '       (image (car (gimp-file-load RUN-NONINTERACTIVE source source)))' \
	    '       (layer (car (gimp-image-merge-visible-layers image CLIP-TO-IMAGE))))' \
	    '  (file-pdf-save RUN-NONINTERACTIVE image layer output output TRUE TRUE FALSE)' \
	    '  (gimp-image-delete image))')" \
	  --batch '(gimp-quit FALSE)'; \
	test -s "$$build_dir/$@"; \
	mv -- "$$build_dir/$@" "$@"

crystal2.pdf: LATEX_INPUT := crystal2.tex
crystal2_wcover.pdf: LATEX_INPUT := \AddToHook{begindocument/end}{\input{crystal2-cover.tex}}\input{crystal2.tex}
crystal2_wcover.pdf: COVER_INPUTS := $(COVER_FILES)
crystal2_wcover.pdf: $(COVER_FILES)

# Allow enough pdfTeX token memory for the tagged book's structure tree.
crystal2.pdf crystal2_wcover.pdf: Makefile $(BOOK_INPUTS)
	@set -eu; \
	build_dir=$$(mktemp -d ./.crystal2-build.XXXXXX); \
	trap 'rm -rf -- "$$build_dir"' EXIT; \
	ln -s -- $(addprefix ../,$(BOOK_INPUTS) $(COVER_INPUTS)) "$$build_dir/"; \
	( cd "$$build_dir"; \
	  export extra_mem_top="$${extra_mem_top:-2800000}"; \
	  pdflatex -halt-on-error -interaction=nonstopmode -jobname="$(@:.pdf=)" '$(LATEX_INPUT)' && \
	  makeindex "$(@:.pdf=.idx)" && \
	  pdflatex -halt-on-error -interaction=nonstopmode -jobname="$(@:.pdf=)" '$(LATEX_INPUT)' ); \
	mv -- "$$build_dir/$@" "$@"
