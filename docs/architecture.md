# System Architecture

## 1. Purpose

This document describes the functional architecture of the self-directed
vehicle cruise-control simulation. The system combines a simplified
longitudinal vehicle plant, a PI speed controller, operating-mode
management and traction-request selection.

## 2. Functional architecture

``` mermaid
flowchart TD
    IN["Driver & scenario inputs<br/>Main / SET / CANCEL / Brake<br/>Driver traction request / Road grade"]
    MM["Mode Manager<br/>OFF / STANDBY / ACTIVE / FAULT<br/>Activation, fault latch, reference capture"]
    SEL["Traction selection<br/>Driver request or PI request"]
    LIM["Actuator command limits<br/>0 to 2,500 N"]
    PLANT["Longitudinal vehicle plant<br/>Traction - drag - rolling - grade"]
    MEAS["Measurements & logging<br/>Vehicle speed / traction / mode"]
    PI["PI speed controller<br/>P + I, saturation and anti-windup"]

    IN --> MM
    IN --> SEL
    MM --> SEL
    MM --> PI
    MEAS --> MM
    MEAS --> PI
    PI --> SEL
    SEL --> LIM
    LIM --> PLANT
    PLANT --> MEAS
```

The diagram is a functional view. It is not a screenshot or exact
reproduction of the Simulink canvas. Signal names and block boundaries
should be aligned with the final cleaned model before release.

## 3. Main subsystems

### 3.1 Mode Manager

The Mode Manager provides: - `mode`: encoded operating state -
`pi_enable`: TRUE only in ACTIVE - `driver_select`: selects the driver
traction request outside ACTIVE - `pi_reset`: holds the PI integrator
reset while inactive - `speed_reference`: stored target captured on an
accepted SET event

The four state encodings are:

  State       Encoding Function
  --------- ---------- ----------------------------------------
  OFF                0 Cruise control switched off
  STANDBY            1 Function available but not regulating
  ACTIVE             2 PI controller regulates speed
  FAULT              3 Fault latched; driver request selected

The Mode Manager was implemented using standard Simulink logic and a
Unit Delay state register with a 0.01 s sample time. Stateflow was not
used in this implementation.

### 3.2 PI Controller

The controller calculates speed error:

\[ e(t)=v\_{`\mathrm{ref}`{=tex}}(t)-v(t) \]

The proportional and integral contributions form the raw traction
request:

\[ u\_{`\mathrm{raw}`{=tex}}(t)=K_p e(t)+K_i x_I(t) \]

The controller includes internal traction saturation and
back-calculation anti-windup. The detailed implementation is described
in [Design Decisions](design_decisions.md).

### 3.3 Traction selection and limits

-   In ACTIVE, the PI traction request is selected.
-   In OFF, STANDBY and FAULT, the driver traction request is selected.
-   The selected request passes through an external traction saturation
    block with lower limit 0 N and upper limit 2,500 N before entering
    the plant.

The driver traction request is represented by a simplified input in the
current simulation. It is not a detailed accelerator-pedal, powertrain
or torque-arbitration model.

### 3.4 Longitudinal vehicle plant

The plant calculates longitudinal acceleration from the sum of traction
and resistive forces:

\[ m`\dot `{=tex}v=F_t-F_a-F_r-F_g \]

where: - (F_t): selected traction force - (F_a): aerodynamic drag -
(F_r): rolling resistance - (F_g): road-gradient force

The model uses:

\[ F_a=`\frac{1}{2}`{=tex}`\rho `{=tex}C_d A v\^2 \]

\[ F_r=C\_{rr}mg`\cos`{=tex}(`\theta`{=tex}) \]

\[ F_g=mg`\sin`{=tex}(`\theta`{=tex}) \]

The road grade input is represented as a ratio; the slope angle is
calculated using
(`\theta`{=tex}=`\arctan`{=tex}(`\mathrm{grade}`{=tex})).

### 3.5 Measurements and feedback

Vehicle speed is fed back to: - the PI controller for speed-error
calculation - the Mode Manager for activation and low-speed
disengagement logic

The project also monitors the selected traction command, stored speed
reference, road grade and operating mode.

## 4. Main plant parameters

  Parameter                                                  Value
  -------------------------------------------------- -------------
  Vehicle mass, (m)                                       1,500 kg
  Air density, (`\rho`{=tex})                          1.225 kg/m³
  Drag coefficient, (C_d)                                     0.30
  Frontal area, (A)                                         2.2 m²
  Aerodynamic coefficient, (0.5`\rho `{=tex}C_d A)         0.40425
  Rolling resistance coefficient, (C\_{rr})                  0.012
  Gravitational acceleration, (g)                        9.81 m/s²
  Nominal initial speed                                   100 km/h

## 5. Controller and actuator parameters

  Parameter                                         Value
  --------------------------------------------- ---------
  Proportional gain, (K_p)                            500
  Integral gain, (K_i)                                 40
  Anti-windup tracking time, (T_t)                    1 s
  Back-calculation gain, (K\_{aw}=1/(K_iT_t))       0.025
  Traction lower limit                                0 N
  Traction upper limit                            2,500 N

These are the values used in the recorded integrated configuration. They
are not claimed to be globally optimal.

## 6. Interfaces

  ---------------------------------------------------------------------------
  Signal                      Direction / use         Description
  --------------------------- ----------------------- -----------------------
  `cruise_main_on`            Input to Mode Manager   Main switch state

  `set_button`                Input to Mode Manager   SET press event;
                                                      rising-edge detection

  `cancel_button`             Input to Mode Manager   CANCEL event;
                                                      rising-edge detection
                                                      used in the test
                                                      harness

  `brake_pressed`             Input to Mode Manager   Brake state

  `vehicle_speed`             Feedback                Measured/simulated
                                                      vehicle speed in m/s

  `speed_valid`               Input to Mode Manager   Speed-signal validity

  `system_fault`              Input to Mode Manager   Aggregated
                                                      critical-fault input

  `driver_traction_request`   Input to traction       Simplified driver
                              selection               traction request in N

  `speed_reference`           Mode Manager output     Captured speed target
                                                      in m/s

  `pi_traction_request`       PI output               Automatic traction
                                                      request in N

  `mode`                      Mode Manager output     Encoded operating mode

  `pi_enable`                 Status output           TRUE in ACTIVE

  `driver_select`             Selector control        TRUE outside ACTIVE

  `pi_reset`                  PI integrator control   Holds integrator reset
                                                      while inactive
  ---------------------------------------------------------------------------

## 7. Implementation boundary

The simulation demonstrates function-level control logic and plant
interaction. It does not model production ECU hardware, real-time
scheduling, network communication, detailed powertrain dynamics,
actuator response, driver monitoring, or a complete functional-safety
architecture.
