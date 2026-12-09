function experimentCombined(synth,p,outDir)
    if ~isfolder(outDir), mkdir(outDir); end
    conditions = {'uneven','mixed','spatial','uneven_mixed','dark_noisy'};
    methods = {'none','gamma','histeq','agcwd','clahe','gaussian','median','bilateral','diffusion','median+diffusion','diffusion+clahe','clahe+diffusion','median+diffusion+clahe','auto'};
    trials = 5;
    rows = cell(0,9);
    scores = zeros(numel(conditions),numel(methods),numel(synth),trials);
    for c = 1:numel(conditions)
        fprintf('Combined: %s\n',conditions{c});
        for i = 1:numel(synth)
            for t = 1:trials
                seed = 600000 + 1000*c + 100*i + t;
                J = robustnessDegrade(synth(i).image,conditions{c},seed);
                for m = 1:numel(methods)
                    [K,choice] = robustnessProcess(J,methods{m});
                    E = cannyEdges(K,p.cannySigma);
                    M = edgeMetrics(E,synth(i).gt,p);
                    scores(c,m,i,t) = M.f1;
                    rows(end+1,:) = {synth(i).name,conditions{c},t,seed,methods{m},choice,M.precision,M.recall,M.f1};
                end
            end
        end
    end
    T = cell2table(rows,'VariableNames',{'Image','Condition','Trial','Seed','Method','Choice','Precision','Recall','F1'});
    writetable(T,fullfile(outDir,'exp6_combined_metrics.csv'));
    G = groupsummary(T,{'Condition','Method'},{'mean','std'},{'Precision','Recall','F1'});
    writetable(G,fullfile(outDir,'exp6_combined_summary.csv'));
    A = mean(reshape(scores,numel(conditions),numel(methods),[]),3);
    fig = figure('Visible','off','Color','w','Position',[100 100 1200 500]);
    imagesc(A,[0 1]); colorbar; colormap(parula);
    set(gca,'XTick',1:numel(methods),'XTickLabel',methods,'YTick',1:numel(conditions),'YTickLabel',conditions,'TickLabelInterpreter','none');
    xtickangle(45); title('Mean F1 under combined degradation');
    for c = 1:numel(conditions)
        for m = 1:numel(methods)
            color = 'k'; if A(c,m)<0.45, color='w'; end
            text(m,c,sprintf('%.2f',A(c,m)),'HorizontalAlignment','center','Color',color,'FontSize',8);
        end
    end
    exportgraphics(fig,fullfile(outDir,'exp6_combined_f1.png'),'Resolution',300); close(fig);
    fig = figure('Visible','off','Color','w','Position',[100 100 1250 850]);
    chosen = {'none','clahe','median+diffusion','auto'};
    tiledlayout(numel(conditions),numel(chosen)+2,'TileSpacing','compact','Padding','compact');
    for c = 1:numel(conditions)
        J = robustnessDegrade(synth(2).image,conditions{c},600000+1000*c+201);
        nexttile; imagesc(J,[0 255]); axis image off; title(conditions{c},'Interpreter','none');
        nexttile; imagesc(synth(2).gt,[0 1]); axis image off; title('Reference');
        for m = 1:numel(chosen)
            K = robustnessProcess(J,chosen{m}); E = cannyEdges(K,p.cannySigma);
            M = edgeMetrics(E,synth(2).gt,p);
            nexttile; imagesc(E,[0 1]); axis image off; title(sprintf('%s: %.2f',chosen{m},M.f1),'Interpreter','none');
        end
    end
    colormap(gray); exportgraphics(fig,fullfile(outDir,'exp6_combined_edges.png'),'Resolution',300); close(fig);
    fprintf('Experiment 6 complete. %d evaluations.\n',height(T));
end
