classdef AuroraVXConsole < handle
    %AURORAVXCONSOLE Live engineering console for AURORA-VX.

    properties
        Figure
        ScenarioDropDown
        SpeedDropDown
        StartButton
        PauseButton
        GnssButton
        RotorButton
        LandButton
        ExportButton
        StatusLabel
        ModeLabel
        Axes3D
        MapAxes
        ErrorAxes
        RotorAxes
        EnergyAxes
        EventLog
        VerificationTable
        Metric
        VehiclePatch
        VehicleVertices
        Path3D
        MapPath
        TargetMarker
        ErrorLine
        UncertaintyLine
        RotorEstimateLines
        RotorTruthLines
        SocLine
        TemperatureLine
        Configuration
        Result
        IsRunning=false
        Paused=false
        StopRequested=false
        RuntimeCommand
        EventLines={}
    end

    methods
        function app=AuroraVXConsole()
            app.RuntimeCommand=vxInitialiseCommand();
            app.Configuration=vxDefaultConfiguration("combined");
            app.buildInterface();
            app.resetDisplay();
        end

        function delete(app)
            if ~isempty(app.Figure) && isvalid(app.Figure)
                delete(app.Figure);
            end
        end

        function result=renderQualificationState(app)
            %RENDERQUALIFICATIONSTATE Populate the UI with a repeatable fault state.
            %
            % The UI release gate uses this method so the exported screenshot
            % exercises live telemetry, navigation degradation, rotor-health
            % monitoring and mission-state annunciation rather than capturing
            % an empty pre-flight shell.

            app.ScenarioDropDown.Value='Combined';
            app.resetDisplay();
            qualification=vxDefaultConfiguration("combined");
            qualification.runtime.baseSampleTime=0.01;
            qualification.runtime.duration=52;
            qualification.runtime.renderEvery=5;
            qualification.runtime.realTimeFactor=0;
            app.Configuration=qualification;
            app.StatusLabel.Text='QUALIFICATION SNAPSHOT | LIVE MODEL EXECUTION';
            app.Result=vxSimulateMission(qualification, ...
                @(telemetry)app.updateDisplay(telemetry));
            app.VerificationTable.Data=app.Result.Verification.Table;
            result=app.Result;
            drawnow;
        end
    end

    methods (Access=private)
        function buildInterface(app)
            app.Figure=uifigure('Name','AURORA-VX Engineering Console',...
                'Position',[70 50 1480 880],'Color',[0.045 0.058 0.070]);
            app.Figure.CloseRequestFcn=@(~,~)app.closeApp();

            root=uigridlayout(app.Figure,[2 1]);
            root.RowHeight={58,'1x'};
            root.Padding=[10 8 10 10];

            bar=uigridlayout(root,[1 11]);
            bar.ColumnWidth={250,170,80,82,82,110,110,95,90,'1x',180};
            bar.Padding=[0 0 0 0];

            uilabel(bar,'Text','AURORA-VX / ENGINEERING CONSOLE',...
                'FontWeight','bold','FontSize',17,'FontColor',[0.90 0.95 0.98]);
            app.ScenarioDropDown=uidropdown(bar,...
                'Items',{'Combined','Nominal','GNSS','Rotor','Energy'},'Value','Combined');
            app.SpeedDropDown=uidropdown(bar,'Items',{'1x','6x','12x'},...
                'ItemsData',[1 6 12],'Value',6);
            app.StartButton=uibutton(bar,'Text','START',...
                'ButtonPushedFcn',@(~,~)app.startMission());
            app.PauseButton=uibutton(bar,'Text','PAUSE',...
                'ButtonPushedFcn',@(~,~)app.togglePause());
            app.GnssButton=uibutton(bar,'Text','INJECT GNSS',...
                'ButtonPushedFcn',@(~,~)app.injectGnss());
            app.RotorButton=uibutton(bar,'Text','INJECT ROTOR',...
                'ButtonPushedFcn',@(~,~)app.injectRotor());
            app.LandButton=uibutton(bar,'Text','SAFE LAND',...
                'ButtonPushedFcn',@(~,~)app.safeLand());
            app.ExportButton=uibutton(bar,'Text','EXPORT','Enable','off',...
                'ButtonPushedFcn',@(~,~)app.exportEvidence());
            app.StatusLabel=uilabel(bar,...
                'Text','READY | TRUTH / ESTIMATE / COMMAND SEPARATED',...
                'HorizontalAlignment','right','FontName','Consolas',...
                'FontColor',[0.62 0.72 0.78]);
            app.ModeLabel=uilabel(bar,'Text','PRE_FLIGHT',...
                'HorizontalAlignment','center','FontWeight','bold',...
                'BackgroundColor',[0.12 0.30 0.42],'FontColor',[1 1 1]);

            tabs=uitabgroup(root);
            live=uitab(tabs,'Title','LIVE');
            engineering=uitab(tabs,'Title','ENGINEERING');
            verification=uitab(tabs,'Title','VERIFICATION');

            grid=uigridlayout(live,[3 4]);
            grid.RowHeight={'1.1x','0.9x',150};
            grid.ColumnWidth={'1.2x','1.2x','0.85x','0.85x'};
            grid.Padding=[8 8 8 8];

            app.Axes3D=uiaxes(grid);
            app.Axes3D.Layout.Row=[1 2];
            app.Axes3D.Layout.Column=[1 2];
            app.styleAxes(app.Axes3D,'QUATERNION 3-D PLANT TRUTH');

            panel=uipanel(grid,'Title','ASSURANCE TELEMETRY',...
                'ForegroundColor',[0.83 0.90 0.94],...
                'BackgroundColor',[0.065 0.080 0.095]);
            panel.Layout.Row=1;
            panel.Layout.Column=[3 4];
            metrics=uigridlayout(panel,[4 3]);
            metrics.Padding=[7 7 7 7];

            app.Metric.Time=app.makeMetric(metrics,1,1,'TIME','0.00 s');
            app.Metric.Altitude=app.makeMetric(metrics,1,2,'ALTITUDE','0.0 m');
            app.Metric.Speed=app.makeMetric(metrics,1,3,'SPEED','0.0 m/s');
            app.Metric.Navigation=app.makeMetric(metrics,2,1,'NAV MODE','INITIALISING');
            app.Metric.GNSS=app.makeMetric(metrics,2,2,'GNSS','TRUE');
            app.Metric.Uncertainty=app.makeMetric(metrics,2,3,'UNCERTAINTY','0.0 m');
            app.Metric.Rotor=app.makeMetric(metrics,3,1,'PROPULSION','NOMINAL');
            app.Metric.SOC=app.makeMetric(metrics,3,2,'SOC','94.0 %');
            app.Metric.Temperature=app.makeMetric(metrics,3,3,'BATTERY TEMP','22.0 C');
            app.Metric.Quaternion=app.makeMetric(metrics,4,1,'Q NORM','1.000000');
            app.Metric.Wrench=app.makeMetric(metrics,4,2,'WRENCH RESIDUAL','0.00');
            app.Metric.Config=app.makeMetric(metrics,4,3,'CONFIG','CFG-VX-2P1-EMBED');

            app.MapAxes=uiaxes(grid);
            app.MapAxes.Layout.Row=2;
            app.MapAxes.Layout.Column=[3 4];
            app.styleAxes(app.MapAxes,'MISSION MAP / TARGET vs TRUTH');

            logPanel=uipanel(grid,'Title','TIME-ORDERED EVENT RECORD',...
                'ForegroundColor',[0.83 0.90 0.94],...
                'BackgroundColor',[0.065 0.080 0.095]);
            logPanel.Layout.Row=3;
            logPanel.Layout.Column=[1 4];
            logLayout=uigridlayout(logPanel,[1 1]);
            app.EventLog=uitextarea(logLayout,'Editable','off',...
                'FontName','Consolas','FontSize',12,...
                'BackgroundColor',[0.035 0.045 0.055],...
                'FontColor',[0.79 0.86 0.90]);

            eng=uigridlayout(engineering,[2 2]);
            app.ErrorAxes=uiaxes(eng);
            app.styleAxes(app.ErrorAxes,'TRUTH–ESTIMATE POSITION ERROR');
            xlabel(app.ErrorAxes,'Time [s]'); ylabel(app.ErrorAxes,'Error [m]');
            app.RotorAxes=uiaxes(eng);
            app.styleAxes(app.RotorAxes,'ROTOR EFFECTIVENESS: ESTIMATE AND TRUTH');
            xlabel(app.RotorAxes,'Time [s]'); ylabel(app.RotorAxes,'Effectiveness');
            ylim(app.RotorAxes,[0.5 1.1]);
            app.EnergyAxes=uiaxes(eng);
            app.EnergyAxes.Layout.Column=[1 2];
            app.styleAxes(app.EnergyAxes,'ENERGY AND THERMAL STATE');
            xlabel(app.EnergyAxes,'Time [s]');
            ylabel(app.EnergyAxes,'SOC [%] / Temperature [C]');

            verificationGrid=uigridlayout(verification,[1 1]);
            app.VerificationTable=uitable(verificationGrid,...
                'ColumnName',{'Requirement ID','Requirement','Limit','Measured','Pass'},...
                'ColumnWidth',{115,420,155,155,70},'RowName',[]);
        end

        function resetDisplay(app)
            if app.IsRunning
                app.StopRequested=true;
                return;
            end
            app.Configuration=vxDefaultConfiguration(lower(string(app.ScenarioDropDown.Value)));
            app.Configuration.runtime.realTimeFactor=app.SpeedDropDown.Value;
            app.Result=[];
            app.Paused=false;
            app.StopRequested=false;
            app.RuntimeCommand=vxInitialiseCommand();
            app.EventLines={
                '[000.00] INFO    SYS-READY        AURORA-VX reference loaded.'
                '[000.00] NOTICE  DATA-SEPARATION  Truth cannot enter avionics control.'
                '[000.00] NOTICE  LIMITATION       Synthetic non-flight configuration.'};
            app.EventLog.Value=app.EventLines;

            cla(app.Axes3D); hold(app.Axes3D,'on');
            route=app.Configuration.mission.waypoints;
            plot3(app.Axes3D,route(:,1),route(:,2),route(:,3),'--','LineWidth',1.3);
            scatter3(app.Axes3D,route(:,1),route(:,2),route(:,3),40,'filled');
            alt=app.Configuration.mission.alternateLanding;
            plot3(app.Axes3D,alt(1),alt(2),alt(3),'p','MarkerSize',13,'LineWidth',1.5);
            app.Path3D=animatedline(app.Axes3D,'LineWidth',1.8);
            [app.VehicleVertices,faces]=app.vehicleGeometry();
            app.VehiclePatch=patch(app.Axes3D,'Faces',faces,...
                'Vertices',app.VehicleVertices,'FaceAlpha',0.88,'EdgeColor','none');
            xlabel(app.Axes3D,'East [m]'); ylabel(app.Axes3D,'North [m]');
            zlabel(app.Axes3D,'Altitude [m]');
            view(app.Axes3D,38,24); axis(app.Axes3D,'equal');
            xlim(app.Axes3D,[-100 880]); ylim(app.Axes3D,[-230 290]); zlim(app.Axes3D,[0 105]);

            cla(app.MapAxes); hold(app.MapAxes,'on');
            plot(app.MapAxes,route(:,1),route(:,2),'--','LineWidth',1.2);
            scatter(app.MapAxes,route(:,1),route(:,2),34,'filled');
            plot(app.MapAxes,alt(1),alt(2),'p','MarkerSize',12,'LineWidth',1.5);
            app.MapPath=animatedline(app.MapAxes,'LineWidth',1.8);
            app.TargetMarker=plot(app.MapAxes,route(2,1),route(2,2),'o',...
                'MarkerSize',10,'LineWidth',1.5);
            axis(app.MapAxes,'equal');
            xlim(app.MapAxes,[-100 880]); ylim(app.MapAxes,[-230 290]);

            cla(app.ErrorAxes); hold(app.ErrorAxes,'on');
            app.ErrorLine=animatedline(app.ErrorAxes,'LineWidth',1.5);
            app.UncertaintyLine=animatedline(app.ErrorAxes,'LineStyle','--','LineWidth',1.2);
            legend(app.ErrorAxes,{'Position error','Reported uncertainty'},'Location','best');

            cla(app.RotorAxes); hold(app.RotorAxes,'on');
            app.RotorEstimateLines=gobjects(4,1);
            app.RotorTruthLines=gobjects(4,1);
            styles={'-','--',':','-.'};
            for index=1:4
                app.RotorEstimateLines(index)=animatedline(app.RotorAxes,...
                    'LineStyle',styles{index},'LineWidth',1.35);
                app.RotorTruthLines(index)=animatedline(app.RotorAxes,...
                    'LineStyle',styles{index},'LineWidth',0.8);
            end
            yline(app.RotorAxes,app.Configuration.health.rotorDetectionThreshold,...
                '--','Detection threshold');

            cla(app.EnergyAxes); hold(app.EnergyAxes,'on');
            app.SocLine=animatedline(app.EnergyAxes,'LineWidth',1.5);
            app.TemperatureLine=animatedline(app.EnergyAxes,'LineStyle','--','LineWidth',1.2);
            legend(app.EnergyAxes,{'SOC [%]','Temperature [C]'},'Location','best');

            app.ModeLabel.Text='PRE_FLIGHT';
            app.StatusLabel.Text='READY | TRUTH / ESTIMATE / COMMAND SEPARATED';
            app.StartButton.Enable='on';
            app.ExportButton.Enable='off';
            app.VerificationTable.Data=cell(0,5);
            drawnow;
        end

        function startMission(app)
            if app.IsRunning, return; end
            app.resetDisplay();
            app.IsRunning=true;
            app.StartButton.Enable='off';
            app.ScenarioDropDown.Enable='off';
            app.SpeedDropDown.Enable='off';
            app.StatusLabel.Text='RUNNING | OPERATIONAL ESTIMATOR + SHADOW ESKF';
            try
                app.Result=vxSimulateMission(app.Configuration,...
                    @(telemetry)app.updateDisplay(telemetry),@()app.consumeCommands());
                app.completeRun();
            catch exception
                app.IsRunning=false;
                app.StartButton.Enable='on';
                app.ScenarioDropDown.Enable='on';
                app.SpeedDropDown.Enable='on';
                app.StatusLabel.Text='ERROR | REVIEW COMMAND WINDOW';
                uialert(app.Figure,exception.message,'AURORA-VX error');
                rethrow(exception);
            end
        end

        function updateDisplay(app,t)
            addpoints(app.Path3D,t.TruePosition(1),t.TruePosition(2),t.TruePosition(3));
            addpoints(app.MapPath,t.TruePosition(1),t.TruePosition(2));
            set(app.TargetMarker,'XData',t.Target(1),'YData',t.Target(2));

            rotation=vxQuaternionToDCM(t.TrueQuaternion);
            transformed=(rotation*app.VehicleVertices.').'+t.TruePosition.';
            set(app.VehiclePatch,'Vertices',transformed);

            positionError=norm(t.TruePosition-t.EstimatedPosition);
            addpoints(app.ErrorLine,t.Time,positionError);
            addpoints(app.UncertaintyLine,t.Time,t.Uncertainty);
            for index=1:4
                addpoints(app.RotorEstimateLines(index),t.Time,t.RotorEffectivenessEstimate(index));
                addpoints(app.RotorTruthLines(index),t.Time,t.RotorEffectivenessTruth(index));
            end
            addpoints(app.SocLine,t.Time,100*t.SOC);
            addpoints(app.TemperatureLine,t.Time,t.Temperature);

            app.Metric.Time.Text=sprintf('%06.2f s',t.Time);
            app.Metric.Altitude.Text=sprintf('%6.1f m',t.TruePosition(3));
            app.Metric.Speed.Text=sprintf('%5.1f m/s',norm(t.Velocity));
            app.Metric.Navigation.Text=char(t.NavigationMode);
            app.Metric.GNSS.Text=char(string(t.GNSSValid));
            app.Metric.Uncertainty.Text=sprintf('%5.2f m',t.Uncertainty);
            if t.RotorConfirmed
                app.Metric.Rotor.Text=sprintf('R%d DEGRADED',t.RotorIndex);
            else
                app.Metric.Rotor.Text='NOMINAL';
            end
            app.Metric.SOC.Text=sprintf('%5.1f %%',100*t.SOC);
            app.Metric.Temperature.Text=sprintf('%5.1f C',t.Temperature);
            app.Metric.Quaternion.Text=sprintf('%.6f',t.QuaternionNorm);
            app.Metric.Wrench.Text=sprintf('%.2f',norm(t.WrenchResidual));
            app.ModeLabel.Text=char(t.Mode);
            app.setModeColour(t.Mode);

            for index=1:numel(t.NewEvents)
                e=t.NewEvents(index);
                app.appendEvent(sprintf('[%06.2f] %-7s %-16s %s',...
                    e.Time,char(e.Severity),char(e.Code),char(e.Message)));
            end
            drawnow limitrate;
        end

        function completeRun(app)
            app.IsRunning=false;
            app.Paused=false;
            app.PauseButton.Text='PAUSE';
            app.StartButton.Enable='on';
            app.ScenarioDropDown.Enable='on';
            app.SpeedDropDown.Enable='on';
            app.ExportButton.Enable='on';
            app.VerificationTable.Data=app.Result.Verification.Table;
            app.StatusLabel.Text=sprintf('COMPLETE | REQUIREMENTS %d/%d',...
                app.Result.Verification.PassCount,app.Result.Verification.TotalCount);
        end

        function command=consumeCommands(app)
            command=app.RuntimeCommand;
            command.pause=app.Paused;
            command.stop=app.StopRequested;
            app.RuntimeCommand.injectGNSS=false;
            app.RuntimeCommand.injectRotor=false;
            app.RuntimeCommand.safeLand=false;
        end

        function togglePause(app)
            if ~app.IsRunning, return; end
            app.Paused=~app.Paused;
            if app.Paused, app.PauseButton.Text='RESUME'; else, app.PauseButton.Text='PAUSE'; end
        end

        function injectGnss(app)
            if app.IsRunning, app.RuntimeCommand.injectGNSS=true; end
        end

        function injectRotor(app)
            if app.IsRunning, app.RuntimeCommand.injectRotor=true; end
        end

        function safeLand(app)
            if app.IsRunning, app.RuntimeCommand.safeLand=true; end
        end

        function exportEvidence(app)
            if isempty(app.Result), return; end
            folder=vxExportEvidence(app.Result);
            uialert(app.Figure,sprintf('Evidence exported to:\n%s',folder),...
                'AURORA-VX export','Icon','success');
        end

        function label=makeMetric(app,parent,row,column,titleText,valueText) %#ok<INUSD>
            panel=uipanel(parent,'BackgroundColor',[0.085 0.102 0.118]);
            panel.Layout.Row=row; panel.Layout.Column=column;
            grid=uigridlayout(panel,[2 1]);
            grid.RowHeight={18,'1x'}; grid.Padding=[5 3 5 3];
            uilabel(grid,'Text',titleText,'FontSize',9,'FontColor',[0.52 0.64 0.70]);
            label=uilabel(grid,'Text',valueText,'FontName','Consolas',...
                'FontSize',14,'FontWeight','bold','FontColor',[0.92 0.96 0.98]);
        end

        function styleAxes(app,ax,titleText) %#ok<INUSD>
            ax.Color=[0.035 0.045 0.055];
            ax.XColor=[0.48 0.58 0.63];
            ax.YColor=[0.48 0.58 0.63];
            ax.ZColor=[0.48 0.58 0.63];
            grid(ax,'on');
            title(ax,titleText,'Color',[0.82 0.90 0.94],'FontWeight','bold');
        end

        function setModeColour(app,mode)
            switch string(mode)
                case "COMPLETE"
                    app.ModeLabel.BackgroundColor=[0.12 0.46 0.28];
                case {"DIVERT","DEGRADED_NAV"}
                    app.ModeLabel.BackgroundColor=[0.63 0.39 0.08];
                case "CONTROLLED_LANDING"
                    app.ModeLabel.BackgroundColor=[0.66 0.18 0.14];
                otherwise
                    app.ModeLabel.BackgroundColor=[0.12 0.30 0.42];
            end
        end

        function appendEvent(app,line)
            app.EventLines{end+1}=line;
            if numel(app.EventLines)>120, app.EventLines=app.EventLines(end-119:end); end
            app.EventLog.Value=app.EventLines;
        end

        function [vertices,faces]=vehicleGeometry(app) %#ok<MANU>
            vertices=[-0.42 -0.20 -0.10;0.42 -0.20 -0.10;0.42 0.20 -0.10;...
                -0.42 0.20 -0.10;-0.32 -0.15 0.12;0.32 -0.15 0.12;...
                0.32 0.15 0.12;-0.32 0.15 0.12;-0.75 -0.75 0;...
                0.75 -0.75 0;0.75 0.75 0;-0.75 0.75 0];
            faces=[1 2 3 4;5 8 7 6;1 5 6 2;2 6 7 3;3 7 8 4;4 8 5 1;...
                9 1 5 9;10 2 6 10;11 3 7 11;12 4 8 12];
        end

        function closeApp(app)
            app.StopRequested=true;
            drawnow;
            delete(app.Figure);
        end
    end
end
