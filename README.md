# Vehicle Cruise Control | Model-Based Development

An independent MATLAB/Simulink project developing and verifying a simplified vehicle cruise-control function.

## System architecture

```mermaid
flowchart LR
    subgraph Inputs[Driver and scenario inputs]
        D[Main switch · SET · CANCEL · Brake]
        U[Driver traction request]
        G[Road grade]
    end

    MM[Mode manager<br/>OFF · STANDBY · ACTIVE · FAULT]
    PI[PI speed controller<br/>Kp = 500 · Ki = 40]
    SEL[Traction request selection]
    SAT[Traction limit<br/>0–2,500 N]
    VP[Longitudinal vehicle plant<br/>Drag · rolling resistance · grade]
    V((Vehicle speed))

    D --> MM
    U --> SEL
    MM -->|Enable · reference · reset| PI
    MM -->|Driver / PI selection| SEL
    PI -->|PI traction request| SEL
    SEL --> SAT --> VP
    G --> VP
    VP --> V
    V -->|Speed feedback| PI
    V -->|Speed supervision| MM
```

## Key engineering elements

- Longitudinal vehicle dynamics and road-load modelling
- PI speed control with saturation and back-calculation anti-windup
- Four-state mode management and driver/controller request selection
- Simulation-based verification of operating modes and grade-disturbance response
- Built in MATLAB Online (basic), R2026b. This version has no Stateflow, so the
  mode manager uses standard Simulink logic blocks and a Unit Delay as state
  memory ([details](docs/design_decisions.md#6-operating-mode-implementation))

**Key results (simulation)**

| Check | Result |
|:--|:--|
| 5% uphill step, controller test | Speed dipped to 96.12 km/h and returned to the ±2% band within 15 s (100 km/h target) |
| Steady uphill traction | Settled at 1,223 N, matching the analytical road-load calculation |
| Actuator limit | Traction stayed within 0–2,500 N on a 15% grade |
| Mode-logic test cases | 16 cases defined, all passed ([status](docs/verification_and_results.md#7-test-case-status)) |

## Technical documentation

- [Architecture](docs/architecture.md) · [Functional specification](docs/functional_specification.md)
- [Verification and results](docs/verification_and_results.md) · [Design decisions](docs/design_decisions.md)

## Model Architecture

The system consists of a vehicle dynamics model, PI cruise controller,
operating-mode manager and traction selection logic.

![Simulink Model Overview](docs/images/Model_overview.png)

[Explore the detailed model architecture](docs/visual_walkthrough.md)

## Simulation Results

One integrated 120 s run of the full model: the driver switches the
function on and sets 100 km/h, the road steps to a 5% uphill grade at
10 s and back to flat at 50 s, and the driver presses CANCEL at 100 s.

![Integrated scenario: operating mode, traction command and vehicle speed](results/scenario_overview.png)

The controller rejects both grade steps (about ±3.8 km/h peak
deviation) and settles at the calculated road-load traction. On CANCEL,
control hands back to the driver request without a traction step.

[Model screenshots](docs/visual_walkthrough.md) ·
[Full verification record](docs/verification_and_results.md)

## Open items

- Automate the test cases as a scripted regression suite.

*Self-directed simulation project; not a production cruise-control system or a physical-vehicle validation.*
