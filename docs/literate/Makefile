PANDOC ?= pandoc
MATH ?= --mathml
ROOT := ../..
PAGE := index.html
SOURCE := $(ROOT)/haskell/PRCoords.lhs

.PHONY: all clean
all: $(PAGE)

$(PAGE): $(SOURCE) style.css Makefile
	$(PANDOC) -f markdown+lhs -t html5 --standalone --toc --toc-depth=2 \
	  $(MATH) \
	  --syntax-highlighting=tango --css=style.css \
	  --metadata title="People's Rectified Coordinates" \
	  --metadata toc-title="Contents" \
	  -o $(PAGE) $(SOURCE)

clean:
	rm -f $(PAGE)
