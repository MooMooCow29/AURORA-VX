classdef AuroraHilEvidenceViewer < handle
    %AURORAHILEVIDENCEVIEWER Display compiled-target timing and fault evidence.
    properties
        Figure
        TimingAxes
        ErrorAxes
        FaultTable
        SummaryLabel
    end
    methods
        function app=AuroraHilEvidenceViewer(evidenceFolder)
            if nargin<1
                projectRoot=AURORA_VX_startup();
                evidenceFolder=fullfile(projectRoot,'reports','v2_2','posix_pil_qualification');
            end
            summary=jsondecode(fileread(fullfile(evidenceFolder,'qualification.json')));
            samples=readtable(fullfile(evidenceFolder,'posix_pil_samples.csv'));
            app.build(summary,samples);
        end
    end
    methods (Access=private)
        function build(app,summary,samples)
            app.Figure=uifigure('Name','AURORA-VX v2.2 PIL/HIL Evidence', ...
                'Position',[100 80 1280 760],'Color',[0.045 0.058 0.070]);
            root=uigridlayout(app.Figure,[3 2]);
            root.RowHeight={86,'1x','1x'}; root.ColumnWidth={'1x','1x'};
            root.Padding=[12 12 12 12];
            app.SummaryLabel=uilabel(root,'Text',sprintf([ ...
                'TARGET: %s   |   SAMPLES: %d   |   CONTROL PERIOD: %.1f ms   |   RESULT: %s\n' ...
                'EXECUTION P99: %.3f us   |   ROUND-TRIP P99: %.3f us   |   BUILD: %s'], ...
                summary.target,summary.samples,summary.control_period_us/1000, ...
                string(summary.passed),summary.execution_ns.p99/1000, ...
                summary.round_trip_us.p99,summary.build_id), ...
                'FontName','Consolas','FontWeight','bold','FontSize',14, ...
                'FontColor',[0.90 0.95 0.98], ...
                'BackgroundColor',[0.08 0.11 0.14]);
            app.SummaryLabel.Layout.Row=1; app.SummaryLabel.Layout.Column=[1 2];
            app.TimingAxes=uiaxes(root); app.TimingAxes.Layout.Row=2; app.TimingAxes.Layout.Column=1;
            histogram(app.TimingAxes,samples.execution_ns/1000,50);
            title(app.TimingAxes,'Compiled controller execution distribution');
            xlabel(app.TimingAxes,'Execution time [us]'); ylabel(app.TimingAxes,'Samples'); grid(app.TimingAxes,'on');
            app.ErrorAxes=uiaxes(root); app.ErrorAxes.Layout.Row=2; app.ErrorAxes.Layout.Column=2;
            semilogy(app.ErrorAxes,samples.sample+1,max(samples.absolute_error,1e-12),'LineWidth',1);
            title(app.ErrorAxes,'Maximum output residual per vector');
            xlabel(app.ErrorAxes,'Qualification vector'); ylabel(app.ErrorAxes,'Absolute residual'); grid(app.ErrorAxes,'on');
            names=string(fieldnames(summary.fault_tests)); values=false(numel(names),1);
            for index=1:numel(names), values(index)=summary.fault_tests.(names(index)); end
            app.FaultTable=uitable(root,'Data',table(names,values,'VariableNames',{'FaultTest','Pass'}), ...
                'ColumnName',{'Fault containment test','Pass'},'RowName',[]);
            app.FaultTable.Layout.Row=3; app.FaultTable.Layout.Column=[1 2];
        end
    end
end
