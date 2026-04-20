cd /home/ubuntu/MAVSDK/cpp

# Configure with an install prefix inside the build dir
cmake -Bbuild -DCMAKE_INSTALL_PREFIX=/home/ubuntu/MAVSDK/cpp/build/install \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS=ON

# Build (use -j4 to not overheat the RPi5)
cmake --build build -j4

# Install — this generates MAVSDKTargets.cmake in the install prefix
cmake --install build


sudo apt install qt6-base-dev \
                 qt6-declarative-dev \
                 qt6-3d-dev

sudo apt install qt6-wayland

sudo apt remove --purge 'qt6*' 'libqt6*'
sudo apt autoremove
sudo apt install qt6-base-dev qt6-declarative-dev qt6-3d-dev

sudo apt install \
    qt6-base-dev \
    qt6-declarative-dev \
    qt6-3d-dev \
    libxkbcommon-dev

sudo apt install qt6-3d-dev libassimp-dev

# Force X11 if needed
export QT_QPA_PLATFORM=xcb

cmake --build /home/ubuntu/Qt6Rpi3DTest/build -j4

cd /home/ubuntu/Qt6Rpi3DTest/build
QT_QPA_PLATFORM=wayland-egl \
QT_PLUGIN_PATH=/usr/lib/aarch64-linux-gnu/qt6/plugins \
./Qt6Rpi3DTest

python3 -m venv .venv
source .venv/bin/activate 
pip install mavproxy mavsdk pymavsdk

git clone recurse-submodules https://github.com/ArduPilot/ardupilot.git
cd ardupilot
Tools/environment_install/install-prereqs-ubuntu.sh -y
. ~/.profile
sim_vehicle.py -v copter --console --map -w
