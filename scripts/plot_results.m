%% plot_results.m - Vehicle Cruise Control result plots
% Required: vehicle_speed [m/s], speed_reference [m/s],
% traction_command [N], mode [0=OFF,1=STANDBY,2=ACTIVE,3=FAULT].
% Optional: gradient [ratio], pi_enable [0/1],
% driver_select [0/1], pi_raw_traction [N before limiting].
% Reads the latest logged signals from the base workspace (or the
% SimulationOutput 'out'). Only if none are there does it fall back to
% results/simulation_results.mat (or simulation_results.mat in the current folder).
% Run from the repository root. Plots existing data, saves the logged signals
% to results/simulation_results.mat and writes PNG/FIG files to results/.
% It does not run the Simulink model.

%% Configuration
cfg.speedLog = 'vehicle_speed';
cfg.referenceLog = 'speed_reference';
cfg.tractionLog = 'traction_command';
cfg.modeLog = 'mode';
cfg.gradientLog = 'gradient';
cfg.piEnableLog = 'pi_enable';
cfg.driverSelectLog = 'driver_select';
cfg.piRawLog = 'pi_raw_traction';
cfg.matFile = 'simulation_results.mat';
cfg.outDir = fullfile(pwd,'results');
cfg.speedToKmh = 3.6; 
cfg.bandPct = 2;
cfg.tractionMin = 0; 
cfg.tractionMax = 2500;

if ~exist(cfg.outDir,'dir')
    mkdir(cfg.outDir); 
end
% Use the latest simulation in the workspace first. Fall back to the saved
% results file only when no logged data is in the workspace.
D = struct();
inWorkspace = evalin('base',sprintf('exist(''%s'',''var'')',cfg.speedLog)) ...
    || evalin('base','exist(''out'',''var'')');
if ~inWorkspace
    matCandidates = {fullfile(cfg.outDir,cfg.matFile), cfg.matFile};
    for k = 1:numel(matCandidates)
        if isfile(matCandidates{k})
            D = load(matCandidates{k});
            fprintf('No simulation data in workspace; using %s\n',matCandidates{k});
            break;
        end
    end
end

%% Load required signals
[tV,v] = getSignal(cfg.speedLog,D);
[tR,r] = getSignal(cfg.referenceLog,D);
[tU,u] = getSignal(cfg.tractionLog,D);
[tM,m] = getSignal(cfg.modeLog,D);

% Save the logged data so the plots can be reproduced without re-running
% the model.
logged = struct('vehicle_speed',timeseries(v,tV), ...
    'speed_reference',timeseries(r,tR), ...
    'traction_command',timeseries(u,tU), ...
    'mode',timeseries(m,tM));
save(fullfile(cfg.outDir,'simulation_results.mat'),'-struct','logged');

%% 1 - Speed tracking with +/- tolerance band
ref = interp1(tR,r,tV,'linear','extrap')*cfg.speedToKmh;
fig = newFigure('Speed tracking'); hold on; grid on; box on;
h(1)=plot(tV,v*cfg.speedToKmh,'LineWidth',1.8);
h(2)=plot(tV,ref,'--','LineWidth',1.5);
h(3)=plot(tV,ref*(1+cfg.bandPct/100),':');
h(4)=plot(tV,ref*(1-cfg.bandPct/100),':');
xlabel('Time [s]'); ylabel('Speed [km/h]'); title('Cruise-Control Speed Tracking');
legend(h,{'Actual speed','Reference','Upper tolerance','Lower tolerance'},'Location','best');
savePlot(fig,'speed_tracking',cfg);

%% 2 - Final traction command and configured limits
h = gobjects(0);
fig = newFigure('Traction response'); hold on; grid on; box on;
h(1)=plot(tU,u,'LineWidth',1.8); h(2)=yline(cfg.tractionMax,'--');
h(3)=yline(cfg.tractionMin,'--');
ylim([-200 2700]);
xlabel('Time [s]'); ylabel('Traction [N]'); title('Final Traction Command');
legend(h,{'Final command','Upper limit','Lower limit'},'Location','best');
savePlot(fig,'traction_response',cfg);

%% 3 - Operating mode
fig = newFigure('Operating mode');
stairs(tM,m,'LineWidth',1.8); grid on; box on;
yticks(0:3); yticklabels({'OFF','STANDBY','ACTIVE','FAULT'}); ylim([-0.4 3.4]);
xlabel('Time [s]'); ylabel('Mode'); title('Cruise-Control Operating-Mode Transitions');
savePlot(fig,'mode_transitions',cfg);

%% 4 - Scenario overview: mode, traction and speed in one figure
% Shared, linked time axis. The mode panel on top explains the traction
% and speed response below, so no extra annotation is drawn.
modeNames = {'OFF','STANDBY','ACTIVE','FAULT'};
% Hide the reference until one has been captured (it is 0 before SET),
% so the speed panel has no vertical jump from 0 to the set speed.
refOv = ref;
refOv(ref <= 0) = NaN;

ax = gobjects(1,3);
fig = newFigure('Scenario overview');
fig.Position(3:4) = [800 820];
tl = tiledlayout(fig,3,1,'TileSpacing','compact','Padding','compact');
title(tl,'Cruise-Control Integrated Scenario');

ax(1) = nexttile(tl); hold on; grid on; box on;
stairs(tM,m,'LineWidth',1.8);
yticks(0:3); yticklabels(modeNames); ylim([-0.4 3.4]);
ylabel('Mode'); title('Operating mode');

ax(2) = nexttile(tl); hold on; grid on; box on;
plot(tU,u,'LineWidth',1.8);
yline(cfg.tractionMax,'--','Upper limit');
yline(cfg.tractionMin,'--','Lower limit');
ylim([-200 2700]); ylabel('Traction [N]'); title('Final traction command');

ax(3) = nexttile(tl); hold on; grid on; box on;
plot(tV,v*cfg.speedToKmh,'LineWidth',1.8);
plot(tV,refOv,'--','LineWidth',1.5);
plot(tV,refOv*(1+cfg.bandPct/100),':','Color',[0.4 0.4 0.4]);
plot(tV,refOv*(1-cfg.bandPct/100),':','Color',[0.4 0.4 0.4],'HandleVisibility','off');
ylabel('Speed [km/h]'); xlabel('Time [s]'); title('Vehicle speed');
legend({'Actual speed','Reference', ...
    sprintf('\\pm%g%% band',cfg.bandPct)},'Location','southeast');

linkaxes(ax,'x'); xlim(ax(1),[min(tV) max(tV)]);
savePlot(fig,'scenario_overview',cfg);

%% 5 - PI enable and driver selection (optional)
% [tP,p,hasP] = trySignal(cfg.piEnableLog,D);
% [tS,s,hasS] = trySignal(cfg.driverSelectLog,D);
% if hasP || hasS
%     fig = figure('Color','w','Name','Control selection'); tiledlayout(2,1);
%     if hasP
%         nexttile; stairs(tP,p,'LineWidth',1.7); grid on; ylim([-0.2 1.2]);
%         yticks([0 1]); yticklabels({'Disabled','Enabled'}); ylabel('PI enable');
%     end
%     if hasS
%         nexttile; stairs(tS,s,'LineWidth',1.7); grid on; ylim([-0.2 1.2]);
%         yticks([0 1]); yticklabels({'Not selected','Selected'});
%         xlabel('Time [s]'); ylabel('Driver selected');
%     end
%     sgtitle('Controller and Driver Selection'); savePlot(fig,'control_selection',cfg);
% end
% 
% %% 6 - PI request before limiting vs final command (optional)
% [tRaw,raw,hasRaw] = trySignal(cfg.piRawLog,D);
% if hasRaw
%     fig = figure('Color','w','Name','Anti-windup evidence'); hold on; grid on; box on;
%     h(1)=plot(tRaw,raw,'LineWidth',1.6); h(2)=plot(tU,u,'LineWidth',1.6);
%     h(3)=yline(cfg.tractionMax,'--','Upper limit'); h(4)=yline(cfg.tractionMin,'--','Lower limit');
%     xlabel('Time [s]'); ylabel('Traction request [N]');
%     title('PI Request Before Limiting vs Final Command');
%     legend(h,{'PI request before limiting','Final command','Upper limit','Lower limit'},'Location','best');
%     savePlot(fig,'anti_windup',cfg);
% end
fprintf('Plots saved to: %s\n',cfg.outDir);

%% Local functions
function [t,y] = getSignal(name,D)
    [t,y,found] = trySignal(name,D);
    if ~found
        error('Required signal "%s" not found. Check To Workspace name.',name); 
    end
end
function [t,y,found] = trySignal(name,D)

    t = [];
    y = [];
    found = false;
    x = [];

    % 1. Check whether signal exists as a field in D
    if isstruct(D) && isfield(D,name)
        x = D.(name);
        found = true;
    end

    % 2. Check whether signal exists as a standalone base-workspace variable
    if ~found
        hasVariable = evalin('base', ...
            sprintf('exist(''%s'',''var'')',name));

        if hasVariable
            x = evalin('base',name);
            found = true;
        end
    end

    % 3. Check whether D itself is a SimulationOutput object
    if ~found && isa(D,'Simulink.SimulationOutput')
        [x,found] = readFromSimOut(D,name);
    end

    % 4. Check whether SimulationOutput object "out" exists in base workspace
    if ~found
        hasOut = evalin('base','exist(''out'',''var'')');

        if hasOut
            simOut = evalin('base','out');

            if isa(simOut,'Simulink.SimulationOutput')
                [x,found] = readFromSimOut(simOut,name);
            end
        end
    end

    if ~found
        return;
    end

    % Convert signal into time and data arrays
    if isa(x,'timeseries')
        t = x.Time(:);
        y = x.Data;

    elseif istimetable(x)
        t = seconds(x.Properties.RowTimes - ...
            x.Properties.RowTimes(1));
        y = x.Variables;

    elseif isstruct(x) && isfield(x,'time') && isfield(x,'signals')
        t = x.time(:);
        y = x.signals(1).values;

    else
        error('Signal %s must be Timeseries, timetable, or Structure-with-time.',name);
    end

    % Ensure data is numeric and correctly oriented
    y = squeeze(double(y));

    if isvector(y)
        y = y(:);
    elseif size(y,1) == numel(t)
        % Already aligned
    elseif size(y,2) == numel(t)
        y = y.';
    else
        error('Time/data size mismatch for %s.',name);
    end

    if size(y,2) ~= 1 || numel(t) ~= numel(y)
        error('Signal %s must be single-channel.',name);
    end

end


function [x,found] = readFromSimOut(simOut,name)

    x = [];

    % First, check directly stored SimulationOutput variables
    try
        x = simOut.get(name);
        found = ~isempty(x);
    catch
        found = false;
    end

    % If not found, check the Signal Logging Dataset
    if ~found
        try
            logsout = simOut.get('logsout');

            if ~isempty(logsout)
                element = logsout.getElement(name);
                x = element.Values;
                found = ~isempty(x);
            end
        catch
            found = false;
        end
    end

end
function fig = newFigure(name)
    % White background and dark text, also when MATLAB uses its dark theme,
    % so the exported plots stay readable on GitHub.
    fig = figure('Color','w','Name',name);
    try
        theme(fig,'light');   % R2025a and later; ignored on older releases
    catch
    end
end
function savePlot(fig,name,cfg)
    exportgraphics(fig,fullfile(cfg.outDir,[name '.png']),'Resolution',200);
    savefig(fig,fullfile(cfg.outDir,[name '.fig']));
end
