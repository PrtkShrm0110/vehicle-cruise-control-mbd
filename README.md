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

**Recorded result:** In the PI-controller test, a 5% uphill-grade disturbance caused speed to fall to 96.12 km/h; the response returned to the ±2% speed band within 15 s. Initial speed and target were 100 km/h.

## Technical documentation

- [Architecture](docs/architecture.md) · [Functional specification](docs/functional_specification.md)
- [Verification and results](docs/verification_and_results.md) · [Design decisions](docs/design_decisions.md)

## Model Architecture

The system consists of a vehicle dynamics model, PI cruise controller,
operating-mode manager and traction selection logic.

![Simulink Model Overview](docs/images/Model_overview.png)

[Explore the detailed model architecture](docs/visual_walkthrough.md)

## Simulation Results

The controller was evaluated under road-gradient disturbances.
The following plot shows vehicle speed recovery after a 5% uphill disturbance.

### Speed Tracking
![Speed Tracking](results/speed_tracking.png)

[Explore all simulation results](docs/visual_walkthrough.md)

*Self-directed simulation project; not a production cruise-control system or a physical-vehicle validation.*
