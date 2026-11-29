#!/usr/bin/env bash
# GAMMA RoboRacer: install ROS 2 Humble + team packages + simulator.
# Run inside Ubuntu 22.04 (native, WSL, VM or distrobox):  bash install_humble.sh
# Safe to run again: steps that are already done are skipped.
set -euo pipefail

SIM_WS="${SIM_WS:-$HOME/sim_ws}"
say()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[warn] %s\033[0m\n' "$*"; }

# 0. Check we are on Ubuntu 22.04 ------------------------------------------------
. /etc/os-release
if [ "${VERSION_CODENAME:-}" != "jammy" ]; then
  echo "This script needs Ubuntu 22.04 (jammy). You are on: ${PRETTY_NAME:-unknown}."
  echo "See the Appendix in the team guide for your setup case."
  exit 1
fi

# 1. Base tools and locale ------------------------------------------------------
say "Installing base tools"
sudo apt-get update
sudo apt-get install -y locales software-properties-common curl git python3-pip python3-venv
sudo locale-gen en_US en_US.UTF-8
sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
export LANG=en_US.UTF-8

# 2. ROS 2 apt repository ---------------------------------------------------------
if ! dpkg -s ros2-apt-source >/dev/null 2>&1; then
  say "Adding the ROS 2 apt repository"
  sudo add-apt-repository -y universe
  ROS_APT_VERSION=$(curl -s https://api.github.com/repos/ros-infrastructure/ros-apt-source/releases/latest \
    | grep -F '"tag_name"' | awk -F'"' '{print $4}')
  curl -L -o /tmp/ros2-apt-source.deb \
    "https://github.com/ros-infrastructure/ros-apt-source/releases/download/${ROS_APT_VERSION}/ros2-apt-source_${ROS_APT_VERSION}.jammy_all.deb"
  sudo dpkg -i /tmp/ros2-apt-source.deb
fi

# 3. ROS 2 Humble -------------------------------------------------------------
say "Installing ROS 2 Humble (this is the long step)"
sudo apt-get update
sudo apt-get upgrade -y
sudo apt-get install -y ros-humble-desktop ros-dev-tools

# 4. rosdep -----------------------------------------------------------------
say "Setting up rosdep"
if [ ! -f /etc/ros/rosdep/sources.list.d/20-default.list ]; then
  sudo rosdep init
fi
rosdep update

# 5. RoboRacer packages --------------------------------------------------------
# urg-node covers Hokuyo LiDARs. A SICK LiDAR would need ros-humble-sick-scan-xd.
say "Installing RoboRacer packages"
sudo apt-get install -y \
  ros-humble-io-context ros-humble-asio-cmake-module \
  ros-humble-ackermann-msgs ros-humble-joy ros-humble-teleop-twist-keyboard \
  ros-humble-slam-toolbox ros-humble-nav2-map-server ros-humble-nav2-lifecycle-manager \
  ros-humble-urg-node

# 6. Simulator workspace (dev-humble branches; main targets Foxy) ------------------
say "Setting up the simulator in $SIM_WS"
mkdir -p "$SIM_WS/src"
[ -d "$SIM_WS/src/f1tenth_gym_ros" ] || \
  git clone -b dev-humble https://github.com/f1tenth/f1tenth_gym_ros "$SIM_WS/src/f1tenth_gym_ros"
# The gym is a plain Python package, kept outside src/ so colcon ignores it.
[ -d "$SIM_WS/f1tenth_gym" ] || \
  git clone -b dev-humble https://github.com/f1tenth/f1tenth_gym "$SIM_WS/f1tenth_gym"

# Python packages go in a venv, never in ~/.local, so they can't clash with ROS.
if [ ! -d "$SIM_WS/.venv" ]; then
  python3 -m venv --system-site-packages "$SIM_WS/.venv"
fi
"$SIM_WS/.venv/bin/pip" install --upgrade pip
"$SIM_WS/.venv/bin/pip" install -e "$SIM_WS/f1tenth_gym"

set +u
# shellcheck disable=SC1091
source /opt/ros/humble/setup.bash
# shellcheck disable=SC1091
source "$SIM_WS/.venv/bin/activate"
set -u
cd "$SIM_WS"
rosdep install -i --from-path src --rosdistro humble -y
colcon build

# 7. Shell setup (bash and zsh) -------------------------------------------------
# Every line checks that Humble exists first, so it does nothing on a distrobox
# host or in other boxes that share this home folder.
say "Adding ROS to your shell startup files"
MARK="# >>> gamma roboracer >>>"
add_block() {  # $1 = rc file, $2 = bash|zsh
  [ -f "$1" ] || touch "$1"
  grep -qF "$MARK" "$1" && return 0
  cat >> "$1" <<EOF

$MARK
if [ -f /opt/ros/humble/setup.$2 ]; then
  source /opt/ros/humble/setup.$2
  [ -f "$SIM_WS/.venv/bin/activate" ] && source "$SIM_WS/.venv/bin/activate"
  [ -f "$SIM_WS/install/local_setup.$2" ] && source "$SIM_WS/install/local_setup.$2"
fi
# <<< gamma roboracer <<<
EOF
}
add_block "$HOME/.bashrc" bash
if [ -f "$HOME/.zshrc" ] || [ "$(basename "${SHELL:-}")" = zsh ]; then
  add_block "$HOME/.zshrc" zsh
fi
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  [ -f "$rc" ] || continue
  if grep -Eq '^[[:space:]]*source /opt/ros/(jazzy|iron|rolling)/setup' "$rc"; then
    warn "$rc sources another ROS distro without a guard. Wrap that line in"
    warn "  if [ -f /opt/ros/<distro>/setup.bash ]; then source ...; fi"
  fi
done

say "Done. Open a new terminal, then check:"
echo "  echo \$ROS_DISTRO                          # prints humble"
echo "  ros2 run demo_nodes_cpp talker            # terminal 1"
echo "  ros2 run demo_nodes_py listener           # terminal 2"
echo "  rviz2"
echo "  ros2 launch f1tenth_gym_ros gym_bridge_launch.py   # the simulator"
