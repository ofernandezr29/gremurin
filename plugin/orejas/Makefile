# gremurin's own Hyprland plugin. Build against the installed Hyprland headers:  make
CXXFLAGS ?= -O2
CXXFLAGS += -shared -fPIC -std=c++2b
ifeq ($(CXX),g++)
    EXTRA_FLAGS = --no-gnu-unique
endif
PKGS = pixman-1 libdrm hyprland pangocairo libinput libudev wayland-server xkbcommon

orejas.so: main.cpp orejas.cpp orejas.hpp
	$(CXX) $(CXXFLAGS) $(EXTRA_FLAGS) main.cpp orejas.cpp -o $@ `pkg-config --cflags $(PKGS)`

clean:
	rm -f orejas.so
