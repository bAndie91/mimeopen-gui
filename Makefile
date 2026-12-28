INSTALL_WRAPPER =
PREFIX = /usr
EXEC_PREFIX = $(PREFIX)/bin

.PHONY: default
default:
	$(error try `make install INSTALL_WRAPPER=sudo´)

.PHONY: dependencies
dependencies:
	# test if dependent perl modules are installed
	perl -c mimeopen-gui

.PHONY: install
install: dependencies
	$(INSTALL_WRAPPER) cp -v --no-preserve=ownership mimeopen-gui $(EXEC_PREFIX)
	$(INSTALL_WRAPPER) ln -snf mimeopen-gui $(EXEC_PREFIX)/xmimeopen
	$(INSTALL_WRAPPER) cp -v --no-preserve=ownership mimeopen-gui.desktop $(PREFIX)/share/applications/
	$(INSTALL_WRAPPER) update-desktop-database
	$(INSTALL_WRAPPER) update-menus
	$(INSTALL_WRAPPER) mkdir -p $(PREFIX)/share/doc/mimeopen-gui/
	$(INSTALL_WRAPPER) cp -v --no-preserve=ownership LICENSE $(PREFIX)/share/doc/mimeopen-gui/

.PHONY: uninstall
uninstall:
	[ ! -e $(EXEC_PREFIX)/xmimeopen ] || $(INSTALL_WRAPPER) rm $(EXEC_PREFIX)/xmimeopen
	[ ! -e $(EXEC_PREFIX)/mimeopen-gui ] || $(INSTALL_WRAPPER) rm $(EXEC_PREFIX)/mimeopen-gui
	[ ! -e $(PREFIX)/share/applications/mimeopen-gui.desktop ] || $(INSTALL_WRAPPER) rm $(PREFIX)/share/applications/mimeopen-gui.desktop
	$(INSTALL_WRAPPER) update-desktop-database
	$(INSTALL_WRAPPER) update-menus
	[ ! -e $(PREFIX)/share/doc/mimeopen-gui/LICENSE ] || $(INSTALL_WRAPPER) rm $(PREFIX)/share/doc/mimeopen-gui/LICENSE
	[ ! -e $(PREFIX)/share/doc/mimeopen-gui/ ] || $(INSTALL_WRAPPER) rmdir $(PREFIX)/share/doc/mimeopen-gui/



THUNAR_UCA_CONFIG_FILE = $(HOME)/.config/Thunar/uca.xml
THUNAR_CUSTOM_ACTION_FILE = thunar-custom-actions/mimeopen.xml

.PHONY: install-thunar-custom-action
install-thunar-custom-action:
	type mimeopen-gui
	$(MAKE) $(THUNAR_UCA_CONFIG_FILE)

$(THUNAR_UCA_CONFIG_FILE): $(THUNAR_CUSTOM_ACTION_FILE)
	xmlinsert $(THUNAR_UCA_CONFIG_FILE) /actions unique-id < $<

