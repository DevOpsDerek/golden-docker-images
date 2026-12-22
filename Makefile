# Golden Docker images. Linux images are listed in images.json.
#
#   make                                       build and test every Linux image
#   make image FAMILY=alpine VERSION=3.25      build and test one image
#   make scan FAMILY=alpine VERSION=3.25       scan one built image (needs Trivy)
#   make lint                                  the same linters as CI

.PHONY: all image scan lifecycle lint clean build-windows test-windows scan-windows
.PHONY: windows-build windows-test windows-lint windows-scan

WINDOWS_VERSION ?=

all: lifecycle
	@set -e; for image in $$(./scripts/images.sh list); do \
	  ./scripts/images.sh build "$${image%%:*}" "$${image##*:}"; \
	  ./scripts/images.sh test "$${image%%:*}" "$${image##*:}"; \
	done

image:
	./scripts/images.sh build "$(FAMILY)" "$(VERSION)"
	./scripts/images.sh test "$(FAMILY)" "$(VERSION)"

scan:
	./scripts/images.sh scan "$(FAMILY)" "$(VERSION)"

lifecycle:
	./scripts/images.sh lifecycle

lint:
	pre-commit run --all-files
	bash ./scripts/validate-windows.sh

clean:
	-docker image rm $$(./scripts/images.sh list | sed 's/:/-golden:/')

# Explicit Windows-only targets; never included in the default Linux targets.
build-windows:
	@test -n "$(WINDOWS_VERSION)" || { echo "Set WINDOWS_VERSION=ltsc2022 or ltsc2025"; exit 1; }
	pwsh -File windows-golden-images/build.ps1 -Version "$(WINDOWS_VERSION)"

test-windows: build-windows
	pwsh -File windows-golden-images/tests/test.ps1 -Version "$(WINDOWS_VERSION)"

scan-windows:
	@test -n "$(WINDOWS_VERSION)" || { echo "Set WINDOWS_VERSION=ltsc2022 or ltsc2025"; exit 1; }
	trivy image --image-src docker --scanners vuln --exit-code 1 --severity CRITICAL,HIGH --ignore-unfixed "windows-golden:$(WINDOWS_VERSION)"

# Windows Server Core targets (manual/on-demand; not part of default Linux-family flows)
# Usage examples:
#   make windows-build
#   make windows-test WINDOWS_VERSION=ltsc2022
#   make windows-scan WINDOWS_VERSION=ltsc2025
windows-build:
	$(MAKE) -C windows-server-core-golden-images build-all

windows-test:
	$(MAKE) -C windows-server-core-golden-images test TARGET_VERSION=$(WINDOWS_VERSION)

windows-lint:
	$(MAKE) -C windows-server-core-golden-images lint

windows-scan:
	@if [ -z "$(WINDOWS_VERSION)" ]; then \
	  echo "Set WINDOWS_VERSION=ltsc2022 or WINDOWS_VERSION=ltsc2025"; \
	  exit 1; \
	fi
	$(MAKE) -C windows-server-core-golden-images scan TARGET_VERSION=$(WINDOWS_VERSION)
