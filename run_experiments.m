function run_experiments(mode)
% RUN_EXPERIMENTS  Edge-aware preprocessing study for ECE 4580.
%
% The proposal's question is unchanged: how contrast enhancement and noise
% reduction change Canny. The homework methods (fixed gamma, histogram
% equalization, Gaussian, median) are the baseline. AGCWD, CLAHE, bilateral
% filtering, and anisotropic diffusion are the comparison. Scores on the
% synthetic charts use geometric boundaries. Scores on photographs are
% agreement with Canny on the untouched photo, and the summary says so.
%
%   run_experiments          full study, writes results/
%   run_experiments('check') library self-check only
%
% From a shell, in this folder:
%   matlab -batch "run_experiments"

    if nargin < 1 || isempty(mode)
        mode = 'all';
    end
    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root, 'src'));
    outDir = fullfile(root, 'results');
    if ~exist(outDir, 'dir')
        mkdir(outDir);
    end

    p = projectParams();
    synth = makeSynthetic();
    realSet = loadRealSet(fullfile(root, 'data', 'real'));

    fprintf('Self-check...\n');
    selfCheck(synth, p, outDir);
    if strcmpi(mode, 'check')
        fprintf('Self-check passed.\n');
        return;
    end

    fprintf('Experiment 1: contrast...\n');
    recs = experimentContrast(synth, p);
    fprintf('Experiment 2: denoise...\n');
    recs = [recs, experimentDenoise(synth, p)]; %#ok<AGROW>
    fprintf('Experiment 3: order...\n');
    recs = [recs, experimentOrder(synth, p)]; %#ok<AGROW>
    fprintf('Experiment 4: pipeline on synthetic charts...\n');
    recs = [recs, experimentPipeline(synth, p)]; %#ok<AGROW>
    if ~isempty(realSet)
        fprintf('Experiment 4: photographs (%d)...\n', numel(realSet));
        recs = [recs, experimentReal(realSet, p)]; %#ok<AGROW>
    else
        fprintf('No photographs in data/real. Synthetic pipeline only.\n');
    end

    writeCsv(fullfile(outDir, 'metrics.csv'), recs);
    writeSummary(fullfile(outDir, 'summary.txt'), recs, p);
    fprintf('Figures...\n');
    makeFigures(synth, realSet, p, outDir, recs);
    fprintf('Done. %d rows in results/metrics.csv\n', numel(recs));

    fprintf('Experiment 5: statistical robustness...\n');
    experimentRobustness(synth, p, outDir);
    fprintf('Experiment 6: combined degradation...\n');
    experimentCombined(synth, p, outDir);
    fprintf('Experiment 7: parameter sensitivity...\n');
    experimentSensitivity(synth, p, outDir);
    fprintf('Experiment 8: natural image generalization...\n');
    experimentGeneralization(p, outDir);
    fprintf('Experiment 9: computational performance...\n');
    experimentRuntime(synth, p, outDir);
    fprintf('All nine experiments complete. Results saved in results/.\n');
end

function selfCheck(synth, p, outDir)
    constant = 128 * ones(32, 32);
    blur = gaussBlur(constant, 1);
    if max(abs(blur(:) - constant(:))) > 1e-8
        error('Gaussian blur changed a constant image.');
    end
    che = claheImage(constant);
    if std(che(:)) > 1e-6
        error('CLAHE changed a constant image (std %.3g).', std(che(:)));
    end
    dark = 25 * ones(64, 64);
    dark(:, 1:32) = 15;
    lifted = agcwd(dark);
    if mean(lifted(:)) <= mean(dark(:)) + 1
        error('AGCWD did not lift a dark image (%.1f -> %.1f).', ...
            mean(dark(:)), mean(lifted(:)));
    end

    fprintf('Clean-image F1 with no preprocessing:\n');
    panels = {};
    titles = {};
    worst = inf;
    for i = 1:numel(synth)
        E = cannyEdges(synth(i).image, p.cannySigma);
        M = edgeMetrics(E, synth(i).gt, p);
        fprintf('  %-8s F1=%.3f  P=%.3f  R=%.3f  det=%d ref=%d\n', ...
            synth(i).name, M.f1, M.precision, M.recall, M.nDet, M.nRef);
        worst = min(worst, M.f1);
        panels{end + 1} = synth(i).gt; %#ok<AGROW>
        titles{end + 1} = sprintf('%s ground truth', synth(i).name); %#ok<AGROW>
        panels{end + 1} = E; %#ok<AGROW>
        titles{end + 1} = sprintf('%s Canny  F1 %.2f', synth(i).name, M.f1); %#ok<AGROW>
    end
    savePanel(fullfile(outDir, 'selfcheck_clean.png'), panels, titles, ...
        numel(synth), 2, 'Clean charts: known boundary and Canny, no preprocessing');
    if worst < 0.70
        error('Clean F1 fell to %.3f. See results/selfcheck_clean.png.', worst);
    end

    expect = {
        'clean', 0, 'none', 'none'
        'dim', 0, 'none', 'agcwd'
        'lowcontrast', 0, 'none', 'clahe'
        'gaussian', 15, 'diffusion', 'none'
        'impulse', 0.05, 'median', 'none'
        'dim_gaussian', 15, 'diffusion', 'none'
        'low_gaussian', 15, 'diffusion', 'none'
        'dim_impulse', 0.05, 'median', 'agcwd'
        };
    fprintf('Pipeline choices on "%s":\n', synth(1).name);
    for k = 1:size(expect, 1)
        J = degradeImage(synth(1).image, expect{k, 1}, expect{k, 2}, synth(1).name);
        [~, info] = autoPipeline(J);
        fprintf(['  %-14s -> %-9s + %-6s   impulse=%.4f  gauss=%.2f  ' ...
            'mean=%.1f  std=%.1f\n'], expect{k, 1}, info.denoise, info.contrast, ...
            info.impulseScore, info.gaussianScore, info.mean, info.std);
        if ~strcmp(info.denoise, expect{k, 3}) || ~strcmp(info.contrast, expect{k, 4})
            error('Pipeline on %s chose %s+%s (%s), expected %s+%s.', ...
                expect{k, 1}, info.denoise, info.contrast, info.label, ...
                expect{k, 3}, expect{k, 4});
        end
    end

    square = synth(strcmp({synth.name}, 'square'));
    brightCases = {'gaussian', 15, 'diffusion', 'none'; 'dim', 0, 'none', 'agcwd'};
    for k = 1:size(brightCases, 1)
        J = degradeImage(square.image, brightCases{k, 1}, brightCases{k, 2}, square.name);
        [~, info] = autoPipeline(J);
        fprintf('  square %-14s -> %s\n', brightCases{k, 1}, info.label);
        if ~strcmp(info.denoise, brightCases{k, 3}) || ~strcmp(info.contrast, brightCases{k, 4})
            error('Square pipeline on %s chose %s+%s, expected %s+%s.', ...
                brightCases{k, 1}, info.denoise, info.contrast, ...
                brightCases{k, 3}, brightCases{k, 4});
        end
    end
end

function recs = experimentContrast(synth, p)
    degradations = {'clean', 'dim', 'lowcontrast'};
    methods = {'none', 'gamma', 'histeq', 'agcwd', 'clahe'};
    bucket = {};
    for i = 1:numel(synth)
        for d = 1:numel(degradations)
            J = degradeImage(synth(i).image, degradations{d}, 0, synth(i).name);
            for m = 1:numel(methods)
                processed = applyContrast(J, methods{m});
                bucket{end + 1} = scoreProcessed('exp1_contrast', ...
                    synth(i).name, degradations{d}, 0, methods{m}, methods{m}, ...
                    processed, synth(i).gt, p, p.cannySigma); %#ok<AGROW>
            end
        end
    end
    recs = [bucket{:}];
end

function recs = experimentDenoise(synth, p)
    noises = {
        'gaussian', 5
        'gaussian', 15
        'gaussian', 30
        'impulse', 0.01
        'impulse', 0.05
        'impulse', 0.10
        };
    methods = {'none', 'gaussian', 'median', 'bilateral', 'diffusion'};
    bucket = {};
    for i = 1:numel(synth)
        for n = 1:size(noises, 1)
            kind = noises{n, 1};
            level = noises{n, 2};
            J = degradeImage(synth(i).image, kind, level, synth(i).name);
            for m = 1:numel(methods)
                processed = applyDenoise(J, methods{m});
                bucket{end + 1} = scoreProcessed('exp2_denoise', ...
                    synth(i).name, kind, level, methods{m}, methods{m}, ...
                    processed, synth(i).gt, p, p.cannySigma); %#ok<AGROW>
            end
        end
        bucket = [bucket, equivalenceRows(synth(i), p)]; %#ok<AGROW>
    end
    recs = [bucket{:}];
end

function rows = equivalenceRows(scene, p)
% A Gaussian prefilter plus Canny at sigma0 is Canny at the combined sigma.
% These rows are scored against the same ground truth, under a different
% experiment id so they do not enter the denoise bar chart.
    sigmaPre = p.gaussSigma;
    sigmaComb = hypot(p.cannySigma, sigmaPre);
    cases = {'clean', 0; 'gaussian', 15};
    rows = {};
    for c = 1:size(cases, 1)
        J = degradeImage(scene.image, cases{c, 1}, cases{c, 2}, scene.name);
        pre = gaussBlur(J, sigmaPre);
        rows{end + 1} = scoreProcessed('exp2_equivalence', scene.name, ...
            cases{c, 1}, cases{c, 2}, 'prefilter_sigma1', 'prefilter_sigma1', ...
            pre, scene.gt, p, p.cannySigma); %#ok<AGROW>
        rows{end + 1} = scoreProcessed('exp2_equivalence', scene.name, ...
            cases{c, 1}, cases{c, 2}, 'matched_canny_sigma', 'matched_canny_sigma', ...
            J, scene.gt, p, sigmaComb); %#ok<AGROW>
    end
end

function recs = experimentOrder(synth, p)
    rows = orderRows();
    bucket = {};
    for i = 1:numel(synth)
        for r = 1:size(rows, 1)
            kind = rows{r, 1};
            level = rows{r, 2};
            label = rows{r, 3};
            J = degradeImage(synth(i).image, kind, level, synth(i).name);
            processed = applySteps(J, {rows{r, 4}, rows{r, 6}}, {rows{r, 5}, rows{r, 7}});
            bucket{end + 1} = scoreProcessed('exp3_order', synth(i).name, ...
                kind, level, label, label, processed, synth(i).gt, p, p.cannySigma); %#ok<AGROW>
        end
    end
    recs = [bucket{:}];
end

function rows = orderRows()
% Sigma 5 on a dim or compressed image is the level where edges are
% recoverable. Sigma 15 on a 0.3-scaled image buries every method.
% Gaussian pairs use diffusion, the edge-preserving smoother from
% experiment 2. Impulse pairs use the median. The proposal pair is
% histogram equalization with the matching classical filter.
    rows = {
        'dim_gaussian', 5, 'histeq_then_gaussian', 'contrast', 'histeq', 'denoise', 'gaussian'
        'dim_gaussian', 5, 'gaussian_then_histeq', 'denoise', 'gaussian', 'contrast', 'histeq'
        'dim_gaussian', 5, 'agcwd_then_diffusion', 'contrast', 'agcwd', 'denoise', 'diffusion'
        'dim_gaussian', 5, 'diffusion_then_agcwd', 'denoise', 'diffusion', 'contrast', 'agcwd'
        'dim_gaussian', 5, 'diffusion_only', 'denoise', 'diffusion', 'contrast', 'none'
        'dim_gaussian', 5, 'agcwd_only', 'contrast', 'agcwd', 'denoise', 'none'
        'dim_impulse', 0.05, 'histeq_then_median', 'contrast', 'histeq', 'denoise', 'median'
        'dim_impulse', 0.05, 'median_then_histeq', 'denoise', 'median', 'contrast', 'histeq'
        'dim_impulse', 0.05, 'agcwd_then_median', 'contrast', 'agcwd', 'denoise', 'median'
        'dim_impulse', 0.05, 'median_then_agcwd', 'denoise', 'median', 'contrast', 'agcwd'
        'low_gaussian', 5, 'histeq_then_gaussian', 'contrast', 'histeq', 'denoise', 'gaussian'
        'low_gaussian', 5, 'gaussian_then_histeq', 'denoise', 'gaussian', 'contrast', 'histeq'
        'low_gaussian', 5, 'clahe_then_diffusion', 'contrast', 'clahe', 'denoise', 'diffusion'
        'low_gaussian', 5, 'diffusion_then_clahe', 'denoise', 'diffusion', 'contrast', 'clahe'
        'low_gaussian', 5, 'diffusion_only', 'denoise', 'diffusion', 'contrast', 'none'
        'low_gaussian', 5, 'clahe_only', 'contrast', 'clahe', 'denoise', 'none'
        };
end

function recs = experimentPipeline(synth, p)
    cases = pipelineCases();
    bucket = {};
    for i = 1:numel(synth)
        for c = 1:size(cases, 1)
            bucket = [bucket, pipelineScores('exp4_pipeline', ...
                synth(i).name, synth(i).image, synth(i).gt, ...
                cases{c, 1}, cases{c, 2}, p)]; %#ok<AGROW>
        end
    end
    recs = [bucket{:}];
end

function recs = experimentReal(realSet, p)
    cases = {'clean', 0; 'dim', 0; 'dim_gaussian', 5; 'impulse', 0.05};
    bucket = {};
    for i = 1:numel(realSet)
        reference = cannyEdges(realSet(i).image, p.cannySigma);
        for c = 1:size(cases, 1)
            bucket = [bucket, pipelineScores('exp4_real', ...
                realSet(i).name, realSet(i).image, reference, ...
                cases{c, 1}, cases{c, 2}, p)]; %#ok<AGROW>
        end
    end
    recs = [bucket{:}];
end

function cases = pipelineCases()
    cases = {
        'gaussian', 15
        'impulse', 0.05
        'dim', 0
        'lowcontrast', 0
        'dim_gaussian', 5
        'dim_impulse', 0.05
        'low_gaussian', 5
        };
end

function bucket = pipelineScores(experiment, imageName, image, gt, kind, level, p)
    J = degradeImage(image, kind, level, imageName);
    denName = classicalDenoiseName(kind);
    den = applyDenoise(J, denName);
    he = applyContrast(J, 'histeq');
    both = applyContrast(den, 'histeq');
    [autoImg, info] = autoPipeline(J);
    specs = {
        'none', 'none', J
        'histeq', 'histeq', he
        'classical_denoise', denName, den
        'classical_then_histeq', [denName '+histeq'], both
        'auto', info.label, autoImg
        };
    bucket = cell(1, size(specs, 1));
    for s = 1:size(specs, 1)
        bucket{s} = scoreProcessed(experiment, imageName, kind, level, ...
            specs{s, 1}, specs{s, 2}, specs{s, 3}, gt, p, p.cannySigma);
    end
end

function name = classicalDenoiseName(kind)
    if contains(kind, 'impulse')
        name = 'median';
    else
        name = 'gaussian';
    end
end

function rec = scoreProcessed(experiment, imageName, degradation, level, method, detail, processed, gt, p, sigma)
    E = cannyEdges(processed, sigma);
    pp = p;
    pp.cannySigma = sigma;
    M = edgeMetrics(E, gt, pp);
    rec.experiment = experiment;
    rec.image = imageName;
    rec.degradation = degradation;
    rec.level = level;
    rec.method = method;
    rec.detail = detail;
    rec.precision = M.precision;
    rec.recall = M.recall;
    rec.f1 = M.f1;
    rec.locDet = M.locDet;
    rec.locRef = M.locRef;
    rec.falseFlat = M.falseFlat;
    rec.nDet = M.nDet;
    rec.nRef = M.nRef;
end

function realSet = loadRealSet(folder)
    realSet = struct('name', {}, 'image', {});
    if ~isfolder(folder)
        return;
    end
    patterns = {'*.png', '*.tif', '*.tiff', '*.jpg', '*.jpeg', '*.bmp'};
    files = [];
    for k = 1:numel(patterns)
        files = [files; dir(fullfile(folder, patterns{k}))]; %#ok<AGROW>
    end
    if isempty(files)
        return;
    end
    [~, idx] = unique(lower({files.name}), 'stable');
    files = files(idx);
    for k = 1:numel(files)
        [~, name] = fileparts(files(k).name);
        realSet(k).name = name; %#ok<AGROW>
        realSet(k).image = loadGrayImage(fullfile(files(k).folder, files(k).name));
    end
end

function writeCsv(path, recs)
    fid = fopen(path, 'w');
    if fid < 0
        error('Could not write %s.', path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, ['experiment,image,degradation,level,method,detail,' ...
        'precision,recall,f1,locDet,locRef,falseFlat,nDet,nRef\n']);
    for k = 1:numel(recs)
        r = recs(k);
        fprintf(fid, '%s,%s,%s,%.6g,%s,%s,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%d,%d\n', ...
            r.experiment, r.image, r.degradation, r.level, r.method, r.detail, ...
            r.precision, r.recall, r.f1, r.locDet, r.locRef, r.falseFlat, ...
            r.nDet, r.nRef);
    end
    clear cleaner;
end

function writeSummary(path, recs, p)
    fid = fopen(path, 'w');
    if fid < 0
        error('Could not write %s.', path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, 'Edge-aware preprocessing for Canny\n');
    fprintf(fid, 'Synthetic F1 uses a %d-pixel Chebyshev tolerance against geometric boundaries.\n', p.tolerance);
    fprintf(fid, 'locDet / locRef are mean Chebyshev distances, capped at %d.\n', p.distCap);
    fprintf(fid, 'falseFlat is the fraction of detections more than %d pixels from every true boundary.\n', p.flatRadius);
    fprintf(fid, 'Photograph F1 (exp4_real) is agreement with Canny on the original photo, not geometric accuracy.\n');
    fprintf(fid, 'Canny sigma = %.2f. High threshold = %.2f of the %gth percentile of the NMS ridge. Low/high = %.2f.\n', ...
        p.cannySigma, p.cannyPeakFraction, p.cannyPeakPercentile, p.cannyLowRatio);
    fprintf(fid, 'Gamma = %.2f. AGCWD alpha = %.2f. CLAHE clip = %.3f on a %dx%d tile grid.\n', ...
        p.gamma, p.agcwdAlpha, p.claheClip, p.claheTiles(1), p.claheTiles(2));
    fprintf(fid, 'Gaussian sigma = %.2f. Median window = %d. Bilateral sigma_s = %.2f, sigma_r = %.1f.\n', ...
        p.gaussSigma, p.medianWindow, p.bilateralSpatial, p.bilateralRange);
    fprintf(fid, 'Diffusion iterations = %d, kappa = %.1f, lambda = %.2f.\n', ...
        p.diffusionIters, p.diffusionKappa, p.diffusionLambda);

    names = {'exp1_contrast', 'exp2_denoise', 'exp2_equivalence', ...
        'exp3_order', 'exp4_pipeline', 'exp4_real'};
    for n = 1:numel(names)
        writeBreakdown(fid, recs, names{n});
    end
    writeEquivalenceGap(fid, recs);
    writeAutoChoices(fid, recs);
    clear cleaner;
end

function writeBreakdown(fid, recs, experiment)
    subset = recs(strcmp({recs.experiment}, experiment));
    fprintf(fid, '\n== %s ==\n', experiment);
    if isempty(subset)
        fprintf(fid, '(no rows)\n');
        return;
    end
    keys = conditionKeys(subset);
    degs = unique(keys, 'stable');
    methods = unique({subset.method}, 'stable');
    for d = 1:numel(degs)
        fprintf(fid, '%s\n', degs{d});
        fprintf(fid, '  %-28s %7s %7s %7s %7s %7s\n', ...
            'method', 'F1', 'P', 'R', 'locRef', 'flat');
        bestF = -inf;
        bestName = '';
        for m = 1:numel(methods)
            hit = subset(strcmp(keys, degs{d}) & ...
                strcmp({subset.method}, methods{m}));
            if isempty(hit)
                continue;
            end
            f1 = mean([hit.f1]);
            fprintf(fid, '  %-28s %7.3f %7.3f %7.3f %7.3f %7.3f\n', methods{m}, ...
                f1, mean([hit.precision]), mean([hit.recall]), ...
                mean([hit.locRef]), mean([hit.falseFlat]));
            if f1 > bestF
                bestF = f1;
                bestName = methods{m};
            end
        end
        fprintf(fid, '  highest mean F1: %s (%.3f)\n', bestName, bestF);
    end
end

function writeEquivalenceGap(fid, recs)
    subset = recs(strcmp({recs.experiment}, 'exp2_equivalence'));
    if isempty(subset)
        return;
    end
    pre = subset(strcmp({subset.method}, 'prefilter_sigma1'));
    matched = subset(strcmp({subset.method}, 'matched_canny_sigma'));
    gaps = zeros(1, numel(pre));
    for k = 1:numel(pre)
        twin = matched(strcmp({matched.image}, pre(k).image) & ...
            strcmp({matched.degradation}, pre(k).degradation) & ...
            abs([matched.level] - pre(k).level) < 1e-9);
        if isempty(twin)
            gaps(k) = nan;
        else
            gaps(k) = abs(pre(k).f1 - twin(1).f1);
        end
    end
    fprintf(fid, '\nMean absolute F1 gap, Gaussian prefilter vs matched Canny sigma: %.3f\n', ...
        mean(gaps, 'omitnan'));
end

function writeAutoChoices(fid, recs)
    subset = recs(strcmp({recs.method}, 'auto'));
    if isempty(subset)
        return;
    end
    fprintf(fid, '\nAutomatic pipeline choices\n');
    fprintf(fid, '  %-16s %-14s %-8s %s\n', 'experiment', 'image', 'F1', 'detail');
    for k = 1:numel(subset)
        fprintf(fid, '  %-16s %-14s %-8.3f %s\n', subset(k).experiment, ...
            subset(k).image, subset(k).f1, subset(k).detail);
    end
end

function makeFigures(synth, realSet, p, outDir, recs)
    steps = findScene(synth, 'steps');
    lines = findScene(synth, 'lines');
    square = findScene(synth, 'square');
    circles = findScene(synth, 'circles');

    overview = {};
    overviewLabels = {};
    for i = 1:numel(synth)
        overview{end + 1} = synth(i).image; %#ok<AGROW>
        overviewLabels{end + 1} = synth(i).name; %#ok<AGROW>
        overview{end + 1} = synth(i).gt; %#ok<AGROW>
        overviewLabels{end + 1} = [synth(i).name ' boundary']; %#ok<AGROW>
    end
    savePanel(fullfile(outDir, 'synthetic_overview.png'), overview, overviewLabels, ...
        numel(synth), 2, 'Synthetic charts and the geometric boundaries used as ground truth');

    [imgs1, lab1] = contrastPanels(steps, 'dim', 0);
    [imgs2, lab2] = contrastPanels(circles, 'lowcontrast', 0);
    savePanel(fullfile(outDir, 'exp1_edges.png'), [imgs1, imgs2], [lab1, lab2], ...
        2, numel(lab1), 'Experiment 1 edges. Top: dim steps. Bottom: low-contrast circles.');
    [enh1, enhLab1] = enhancedPanels(steps, 'dim', 0);
    [enh2, enhLab2] = enhancedPanels(circles, 'lowcontrast', 0);
    savePanel(fullfile(outDir, 'exp1_enhanced.png'), [enh1, enh2], [enhLab1, enhLab2], ...
        2, numel(enhLab1), 'Experiment 1 intensities. The photographs change. The edge maps above do not.');
    saveGroupedBars(fullfile(outDir, 'exp1_f1.png'), recs, 'exp1_contrast', ...
        'Experiment 1 mean F1, contrast only');

    [imgs3, lab3] = denoisePanels(lines, 'gaussian', 15);
    [imgs4, lab4] = denoisePanels(lines, 'impulse', 0.05);
    savePanel(fullfile(outDir, 'exp2_edges.png'), [imgs3, imgs4], [lab3, lab4], ...
        2, numel(lab3), 'Experiment 2 on the line chart. Top: Gaussian sigma 15. Bottom: 5% impulse.');
    saveGroupedBars(fullfile(outDir, 'exp2_f1.png'), recs, 'exp2_denoise', ...
        'Experiment 2 mean F1, denoise only');
    saveEquivalenceFigure(fullfile(outDir, 'exp2_gaussian_equivalence.png'), lines, p);

    orderLabels = {'histeq_then_gaussian', 'gaussian_then_histeq', ...
        'agcwd_then_diffusion', 'diffusion_then_agcwd'};
    [imgs5, lab5] = orderPanels(steps, 'dim_gaussian', 5, orderLabels);
    [imgs5b, lab5b] = orderPanels(square, 'dim_gaussian', 5, orderLabels);
    savePanel(fullfile(outDir, 'exp3_edges.png'), [imgs5, imgs5b], [lab5, lab5b], ...
        2, numel(lab5), 'Experiment 3, dim image plus Gaussian noise sigma 5. Top: steps. Bottom: square.');
    saveGroupedBars(fullfile(outDir, 'exp3_f1.png'), recs, 'exp3_order', ...
        'Experiment 3 mean F1 by operation order');

    [imgs6, lab6] = pipelinePanels(circles.image, circles.gt, circles.name, ...
        'dim_gaussian', 5, 'ground truth');
    panelImgs = imgs6;
    panelLabs = lab6;
    nRows = 1;
    if ~isempty(realSet)
        photo = realSet(1);
        reference = cannyEdges(photo.image, p.cannySigma);
        [imgs7, lab7] = pipelinePanels(photo.image, reference, photo.name, ...
            'dim_gaussian', 5, 'Canny on original');
        panelImgs = [imgs6, imgs7];
        panelLabs = [lab6, lab7];
        nRows = 2;
    end
    savePanel(fullfile(outDir, 'exp4_edges.png'), panelImgs, panelLabs, ...
        nRows, numel(lab6), 'Experiment 4. Proposal arms and the automatic pipeline on a dim, noisy image.');
    saveGroupedBars(fullfile(outDir, 'exp4_f1.png'), recs, 'exp4_pipeline', ...
        'Experiment 4 mean F1 on synthetic charts');
    if any(strcmp({recs.experiment}, 'exp4_real'))
        saveGroupedBars(fullfile(outDir, 'exp4_real_f1.png'), recs, 'exp4_real', ...
            'Photograph agreement with Canny on the original');
    end
end

function scene = findScene(synth, name)
    scene = synth(strcmp({synth.name}, name));
    scene = scene(1);
end

function [imgs, labels] = enhancedPanels(scene, kind, level)
    methods = {'none', 'gamma', 'histeq', 'agcwd', 'clahe'};
    J = degradeImage(scene.image, kind, level, scene.name);
    imgs = cell(1, numel(methods));
    labels = methods;
    for m = 1:numel(methods)
        imgs{m} = applyContrast(J, methods{m});
    end
end

function [imgs, labels] = contrastPanels(scene, kind, level)
    methods = {'none', 'gamma', 'histeq', 'agcwd', 'clahe'};
    J = degradeImage(scene.image, kind, level, scene.name);
    imgs = {J, scene.gt};
    labels = {'degraded', 'ground truth'};
    for m = 1:numel(methods)
        imgs{end + 1} = cannyEdges(applyContrast(J, methods{m})); %#ok<AGROW>
        labels{end + 1} = methods{m}; %#ok<AGROW>
    end
end

function [imgs, labels] = denoisePanels(scene, kind, level)
    methods = {'none', 'gaussian', 'median', 'bilateral', 'diffusion'};
    J = degradeImage(scene.image, kind, level, scene.name);
    imgs = {J, scene.gt};
    labels = {'degraded', 'ground truth'};
    for m = 1:numel(methods)
        imgs{end + 1} = cannyEdges(applyDenoise(J, methods{m})); %#ok<AGROW>
        labels{end + 1} = methods{m}; %#ok<AGROW>
    end
end

function [imgs, labels] = orderPanels(scene, kind, level, methodLabels)
    catalog = orderRows();
    J = degradeImage(scene.image, kind, level, scene.name);
    imgs = {J, scene.gt};
    labels = {'degraded', 'ground truth'};
    for m = 1:numel(methodLabels)
        row = catalog(strcmp(catalog(:, 3), methodLabels{m}) & strcmp(catalog(:, 1), kind), :);
        processed = applySteps(J, {row{1, 4}, row{1, 6}}, {row{1, 5}, row{1, 7}});
        imgs{end + 1} = cannyEdges(processed); %#ok<AGROW>
        labels{end + 1} = methodLabels{m}; %#ok<AGROW>
    end
end

function [imgs, labels] = pipelinePanels(image, reference, seedKey, kind, level, refLabel)
    J = degradeImage(image, kind, level, seedKey);
    denName = classicalDenoiseName(kind);
    [autoImg, info] = autoPipeline(J);
    imgs = {J, reference, ...
        cannyEdges(J), ...
        cannyEdges(applyContrast(J, 'histeq')), ...
        cannyEdges(applyDenoise(J, denName)), ...
        cannyEdges(applyContrast(applyDenoise(J, denName), 'histeq')), ...
        cannyEdges(autoImg)};
    labels = {'degraded', refLabel, 'none', 'histeq', ...
        ['classical ' denName], 'classical then histeq', info.label};
end

function saveEquivalenceFigure(path, scene, p)
    sigmaComb = hypot(p.cannySigma, p.gaussSigma);
    J = degradeImage(scene.image, 'gaussian', 15, scene.name);
    pre = cannyEdges(gaussBlur(J, p.gaussSigma), p.cannySigma);
    matched = cannyEdges(J, sigmaComb);
    savePanel(path, {J, scene.gt, pre, matched}, ...
        {'Gaussian noise 15', 'ground truth', ...
        sprintf('prefilter sigma %.1f, then Canny sigma %.1f', p.gaussSigma, p.cannySigma), ...
        sprintf('Canny sigma %.2f', sigmaComb)}, ...
        1, 4, 'Gaussian prefiltering retunes Canny sigma. Line chart, noise sigma 15.');
end

function saveGroupedBars(path, recs, experiment, titleStr)
    subset = recs(strcmp({recs.experiment}, experiment));
    if isempty(subset)
        return;
    end
    methods = unique({subset.method}, 'stable');
    keys = conditionKeys(subset);
    degs = unique(keys, 'stable');
    data = nan(numel(degs), numel(methods));
    for d = 1:numel(degs)
        for m = 1:numel(methods)
            hit = subset(strcmp(keys, degs{d}) & ...
                strcmp({subset.method}, methods{m}));
            if ~isempty(hit)
                data(d, m) = mean([hit.f1]);
            end
        end
    end
    fig = figure('Visible', 'off', 'Color', 'w', 'Position', [60 60 1200 520]);
    bar(data);
    ylim([0 1]);
    ylabel('Mean F1');
    set(gca, 'XTick', 1:numel(degs), 'XTickLabel', degs, ...
        'XTickLabelRotation', 30, 'TickLabelInterpreter', 'none');
    legend(methods, 'Interpreter', 'none', 'Location', 'eastoutside');
    title(titleStr, 'Interpreter', 'none');
    grid on;
    exportgraphics(fig, path, 'Resolution', 140);
    close(fig);
end

function keys = conditionKeys(subset)
    keys = cell(1, numel(subset));
    for k = 1:numel(subset)
        if subset(k).level == 0
            keys{k} = subset(k).degradation;
        else
            keys{k} = sprintf('%s %g', subset(k).degradation, subset(k).level);
        end
    end
end

function savePanel(path, imgs, labels, nRows, nCols, superTitle)
    fig = figure('Visible', 'off', 'Color', 'w', ...
        'Position', [40 40 max(900, 210 * nCols) max(280, 230 * nRows)]);
    for k = 1:numel(imgs)
        subplot(nRows, nCols, k);
        I = imgs{k};
        if islogical(I)
            imagesc(~I);
            clim([0 1]);
        else
            imagesc(I);
            clim([0 255]);
        end
        axis image off;
        title(labels{k}, 'Interpreter', 'none', 'FontSize', 8);
    end
    colormap(gray(256));
    sgtitle(superTitle, 'Interpreter', 'none');
    exportgraphics(fig, path, 'Resolution', 130);
    close(fig);
end
