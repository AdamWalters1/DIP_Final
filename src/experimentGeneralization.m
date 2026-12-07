function experimentGeneralization(p,outDir)
    if ~isfolder(outDir), mkdir(outDir); end
    root = fileparts(fileparts(mfilename('fullpath')));
    files = dir(fullfile(root,'data','robustness_real','*.png'));
    if isempty(files), error('No images in data/robustness_real.'); end
    conditions = {'clean','gaussian15','impulse5','uneven','mixed','spatial','uneven_mixed','dark_noisy'};
    methods = {'none','gamma','histeq','agcwd','clahe','gaussian','median','bilateral','diffusion','median+diffusion','diffusion+clahe','auto'};
    trials = 3;
    rows = cell(0,9);
    for i=1:numel(files)
        I = loadGrayImage(fullfile(files(i).folder,files(i).name));
        [~,name] = fileparts(files(i).name);
        reference = cannyEdges(I,p.cannySigma);
        fprintf('Generalization: %s\n',name);
        for c=1:numel(conditions)
            count=trials; if c==1 || c==4, count=1; end
            for t=1:count
                seed=800000+1000*i+100*c+t;
                J=robustnessDegrade(I,conditions{c},seed);
                for m=1:numel(methods)
                    [K,choice]=robustnessProcess(J,methods{m});
                    M=edgeMetrics(cannyEdges(K,p.cannySigma),reference,p);
                    rows(end+1,:)={name,conditions{c},t,seed,methods{m},choice,M.precision,M.recall,M.f1};
                end
            end
        end
    end
    T=cell2table(rows,'VariableNames',{'Image','Condition','Trial','Seed','Method','Choice','Precision','Recall','F1'});
    writetable(T,fullfile(outDir,'exp8_generalization_metrics.csv'));
    G=groupsummary(T,{'Condition','Method'},{'mean','std'},{'Precision','Recall','F1'});
    writetable(G,fullfile(outDir,'exp8_generalization_summary.csv'));
    A=zeros(numel(conditions),numel(methods));
    for c=1:numel(conditions)
        for m=1:numel(methods)
            idx=strcmp(T.Condition,conditions{c}) & strcmp(T.Method,methods{m});
            A(c,m)=mean(T.F1(idx));
        end
    end
    fig=figure('Visible','off','Color','w','Position',[100 100 1200 550]);
    imagesc(A,[0 1]); colorbar; colormap(parula);
    set(gca,'XTick',1:numel(methods),'XTickLabel',methods,'YTick',1:numel(conditions),'YTickLabel',conditions,'TickLabelInterpreter','none');
    xtickangle(45); title('Mean agreement with clean photograph Canny edges');
    for c=1:numel(conditions)
        for m=1:numel(methods)
            color='k'; if A(c,m)<0.45, color='w'; end
            text(m,c,sprintf('%.2f',A(c,m)),'HorizontalAlignment','center','Color',color,'FontSize',8);
        end
    end
    exportgraphics(fig,fullfile(outDir,'exp8_generalization_f1.png'),'Resolution',300); close(fig);
    fprintf('Experiment 8 complete. %d evaluations.\n',height(T));
end
