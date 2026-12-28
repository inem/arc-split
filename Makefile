all: open-split split-urls

%: %.swift
	swiftc -O $< -o $@
