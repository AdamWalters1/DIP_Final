function experimentRobustness(synth, p, outDir)

    methods = {'none', 'gaussian', 'median', ...
               'bilateral', 'diffusion', 'auto'};

    noiseTypes = {'gaussian', 'impulse'};

    levels = {[0 5 10 15 20 25 30 40 50], ...
              [0 0.01 0.02 0.05 0.10 0.15 0.20]};

    nTrials = 10;
    rows = cell(0, 10);

    oldRng = rng;
    cleanup = onCleanup(@() rng(oldRng));

    for k = 1:numel(noiseTypes)

        kind = noiseTypes{k};
        currentLevels = levels{k};

        scores = zeros(numel(currentLevels), ...
            numel(methods), numel(synth), nTrials);

        for l = 1:numel(currentLevels)

            level = currentLevels(l);

            fprintf('Robustness: %s, level %.3f\n', ...
                kind, level);

            for i = 1:numel(synth)

                I = double(synth(i).image);
                reference = synth(i).gt;

                for t = 1:nTrials

                    seed = 500000 + k*100000 + ...
                        l*1000 + i*100 + t;

                    rng(seed, 'twister');

                    J = I;

                    if strcmp(kind, 'gaussian')

                        J = I + level*randn(size(I));

                    elseif level > 0

                        n = round(level*numel(I));
                        idx = randperm(numel(I), n);
                        half = floor(n/2);

                        J(idx(1:half)) = 0;
                        J(idx(half+1:end)) = 255;

                    end

                    J = min(255, max(0, J));

                    for m = 1:numel(methods)

                        method = methods{m};

                        if strcmp(method, 'auto')
                            K = autoPipeline(J);
                        else
                            K = applyDenoise(J, method);
                        end

                        E = cannyEdges(K, p.cannySigma);
                        M = edgeMetrics(E, reference, p);

                        scores(l,m,i,t) = M.f1;

                        rows(end+1,:) = { ...
                            synth(i).name, kind, level, ...
                            t, seed, method, ...
                            M.precision, M.recall, ...
                            M.f1, M.falseFlat};

                    end

                end
            end
        end

        fig = figure('Visible', 'off', ...
            'Color', 'w', 'Position', [100 100 1000 600]);

        hold on;
        colors = lines(numel(methods));

        for m = 1:numel(methods)

            values = reshape(scores(:,m,:,:), ...
                numel(currentLevels), []);

            avg = mean(values, 2);
            deviation = std(values, 0, 2);

            if strcmp(kind, 'impulse')
                x = currentLevels*100;
            else
                x = currentLevels;
            end

            errorbar(x, avg, deviation, ...
                'Color', colors(m,:), ...
                'LineWidth', 1.5, ...
                'Marker', 'o', ...
                'MarkerSize', 5, ...
                'DisplayName', methods{m});

        end

        if strcmp(kind, 'gaussian')
            xlabel('Gaussian noise standard deviation');
            title('Robustness to Gaussian Noise');
        else
            xlabel('Impulse noise density (%)');
            title('Robustness to Impulse Noise');
        end

        ylabel('F1 Score');
        ylim([0 1.05]);
        grid on;
        box on;
        legend('Location', 'southwest');
        hold off;

        exportgraphics(fig, fullfile(outDir, ...
            ['exp5_' kind '_robustness.png']), ...
            'Resolution', 300);

        close(fig);

    end

    T = cell2table(rows, 'VariableNames', { ...
        'Image', 'NoiseType', 'NoiseLevel', ...
        'Trial', 'Seed', 'Method', ...
        'Precision', 'Recall', 'F1', 'FalseFlat'});

    writetable(T, fullfile(outDir, ...
        'exp5_robustness_metrics.csv'));

    G = groupsummary(T, ...
        {'NoiseType', 'NoiseLevel', 'Method'}, ...
        {'mean', 'std'}, ...
        {'Precision', 'Recall', 'F1', 'FalseFlat'});

    writetable(G, fullfile(outDir, ...
        'exp5_robustness_summary.csv'));

    fprintf('Experiment 5 complete. %d trials recorded.\n', ...
        height(T));

end