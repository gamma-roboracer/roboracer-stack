# roboracer-stack

GAMMA RoboRacer's code for the car and the simulator, in one repository.

## Layout

| Folder | What goes there | Owner |
| --- | --- | --- |
| `perception/` | LiDAR processing, opponent detection and tracking | Team 1, Perception and Racecraft |
| `localization/` | Mapping, particle filter, state estimation | Team 2, Localization |
| `planning/` | Racelines, overtaking, behaviour | Team 3, Planning |
| `control/` | Pure pursuit, MPC, vehicle model | Team 4, Control and Vehicle Dynamics |
| `integration/` | Launch files, Docker, install script, CI, tools | Team 5, Integration, Simulation and Tooling |
| `hardware/` | Car drivers config, VESC and LiDAR settings, wiring notes | Team 6, Vehicle Hardware |
| `labs/` | Course labs, one folder per member | Everyone |
| `maps/` | Track maps (small `.pgm`/`.png` + `.yaml` only) | Team 2 |
| `params/` | Shared parameter files | Everyone, reviewed by the owning team |

## Getting started

1. Set up Ubuntu 22.04 with ROS 2 Humble using the team guide.
   The install script is in `integration/scripts/install_humble.sh`.
2. Clone this repo: `git clone git@github.com:gamma-roboracer/roboracer-stack.git`

## How we work

- Nobody pushes to `main`. Make a branch, push it, open a pull request, and get one review.
- One branch per task, named `<yourname>/<short-task>`, for example `sara/lab1`.
- Rosbags, videos and large maps go on the shared drive, never in git (link in the team channel).
- If you are stuck for more than 30 minutes, ask in the help channel.
