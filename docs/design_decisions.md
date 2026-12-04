# Engineering Design Decisions

This document records the main design choices made during development of
the self-directed cruise-control model. Values are project-specific
starting points and should not be interpreted as production
calibrations.

## 1. Longitudinal vehicle plant

**Decision:** use a simplified force-balance model.

\[ m`\dot `{=tex}v=F_t-F_a-F_r-F_g \]

**Reasoning:** this model is sufficient to study speed regulation, grade
disturbances and traction demand without requiring a detailed engine,
transmission or tyre model.

**Trade-off:** the plant is transparent and computationally simple, but
omits powertrain dynamics, actuator delays, drivetrain losses, tyre
slip, detailed road-load maps and many real-vehicle effects.

## 2. PI controller instead of proportional-only control

**Decision:** use PI speed control.

\[ e=v\_{`\mathrm{ref}`{=tex}}-v \]

\[ u\_{`\mathrm{raw}`{=tex}}=K_pe+K_ix_I \]

**Reasoning:** proportional-only control produced a steady-state speed
error on a sustained uphill grade. Integral action accumulated the
additional traction demand needed to maintain the target speed.

**Trade-off:** integral action improves steady-state tracking but
introduces the possibility of integrator windup when the traction
command is limited.

## 3. Controller calibration

**Selected integrated values:** (K_p=500), (K_i=40).

The gains were compared through simulation. At (K_i=40), the recorded
proportional-gain comparison was:

  -----------------------------------------------------------------------
                 Kp     Maximum speed Approx. overshoot  Maximum traction
                                         above 100 km/h 
  ----------------- ----------------- ----------------- -----------------
                250       28.2831 m/s            1.819%        1,616.28 N

                500       27.7846 m/s           0.0246%        1,408.31 N

                750       27.7778 m/s  Essentially zero        1,329.40 N
                                        in the recorded 
                                                 result 
  -----------------------------------------------------------------------

Kp = 500 was retained as a compromise between small overshoot and
response behaviour. Kp = 750 produced a lower peak traction in that
comparison, but the recorded settling-time assessment did not show a
clear overall advantage. Kp = 500, Ki = 40 is therefore a provisional
project calibration, not a formally optimised solution.

## 4. Traction saturation

**Decision:** limit the traction command to 0--2,500 N.

**Reasoning:** the simulated controller should not request negative
traction or exceed the selected actuator-command ceiling.

**Trade-off:** saturation represents a simplified command constraint. It
does not model a real motor/engine torque envelope, speed-dependent
power limit, battery/fuel-cell limit, thermal derating or drivetrain
constraints.

## 5. Back-calculation anti-windup

**Decision:** implement back-calculation anti-windup around the PI
output saturation.

The implementation uses:

\[
u\_{`\mathrm{sat}`{=tex}}=`\operatorname{sat}`{=tex}(u\_{`\mathrm{raw}`{=tex}})
\]

\[
`\dot{x}`{=tex}*I=e+K*{aw}(u\_{`\mathrm{sat}`{=tex}}-u\_{`\mathrm{raw}`{=tex}})
\]

The proportional branch receives the original speed error. The corrected
error is applied only to the integrator input.

The selected tracking time constant was (T_t=1) s. With (K_i=40):

\[ K\_{aw}=`\frac{1}{K_iT_t}`{=tex}=0.025 \]

**Reasoning:** back-calculation feeds the difference between saturated
and unsaturated commands back to the integrator so that the integral
state can unwind when the actuator command is limited.

**Trade-off:** the tracking time constant influences how quickly the
integrator unwinds. The value of 1 s was selected as a moderate starting
point; it was not derived from a physical actuator model or formally
optimised.

## 6. Operating-mode implementation

**Decision:** use four operating modes: OFF, STANDBY, ACTIVE and FAULT.

**Reasoning:** separating availability from active regulation makes the
activation and disengagement behaviour explicit. A separate FAULT state
supports simplified fault latching and a defined fallback to the driver
traction request.

**Implementation constraint:** Stateflow was not available in the MATLAB
Online Basic environment used for this project. The Mode Manager was
therefore built from standard Simulink logic and a discrete Unit Delay
state register with a 0.01 s sample time.

**Trade-off:** this avoids a Stateflow dependency, but the cascaded
logic is less readable than a well-structured state-chart
implementation. The final model should use clear subsystem boundaries
and signal names.

## 7. Fault latching and driver-request fallback

**Decision:** critical faults take priority over normal transitions and
remain latched until the fault clears and the main switch is OFF.

**Reasoning:** clearing the fault signal alone should not automatically
re-enable cruise control in this simplified function.

**Assumption:** the driver traction-request path remains available
during cruise-control FAULT. This is a simulation assumption, not a
demonstrated vehicle safety mechanism.

## 8. Speed-reference capture

**Decision:** capture current vehicle speed only when a valid SET event
is accepted, then hold the stored value.

**Reasoning:** the selected speed should not follow subsequent changes
in measured vehicle speed.

**Implementation detail:** the SET event is detected as a rising edge. A
test captured 20 m/s and retained that reference after measured speed
changed to 22 m/s.

## 9. Integrator reset and handover preload

**Decision:** reset/hold the PI integrator while cruise control is
inactive and preload its initial condition from the driver traction
request divided by (K_i).

\[ x\_{I,0}=`\frac{F_{\mathrm{driver}}}{K_i}`{=tex} \]

**Reasoning:** a zero integrator state caused a traction-command drop
when the PI request was first selected. Preloading matched the PI
integral contribution to the driver request at the tested operating
point.

**Trade-off:** the test demonstrated the handover at approximately zero
speed error and the tested driver request. It does not prove bumpless
transfer for arbitrary operating conditions. More complete handover
logic may need to account for proportional contribution, actuator
dynamics, rate limits and controller state tracking.

## 10. Scope boundaries

The following were intentionally not implemented in version 1.0: -
RESUME function - Detailed accelerator-pedal and powertrain torque
arbitration - Traction-command rate limiting - Detailed motor/engine and
transmission dynamics - Production-grade sensor diagnostics and fault
reactions - AUTOSAR integration, code generation and ECU deployment -
ISO 26262 work products or safety validation

These boundaries keep the project focused on a demonstrable model-based
control and verification exercise.
