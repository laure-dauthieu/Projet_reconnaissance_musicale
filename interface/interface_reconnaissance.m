function fig = interface_reconnaissance()
%INTERFACE_RECONNAISSANCE  Interface de démonstration et de réglage.
%
%   À gauche : on choisit une requête (micro, extrait de la base ou fichier,
%   avec un bruit si on veut), on règle les paramètres, puis IDENTIFIER.
%   À droite : le morceau trouvé, le spectrogramme avec ses pics,
%   l'histogramme des δ et les meilleurs scores.
%
%   Fichiers dans cache/ :
%     index_base.mat    l'index des 100 morceaux (suffit pour identifier)
%     base.mat          titres, artistes, genres (facultatif)
%     signaux_base.mat  les signaux à 8 kHz (non fourni, 184 Mo) : pour prendre
%                       un extrait de la base, ou reconstruire l'index si on change N, F...
%
%   Écrite dans un .m plutôt qu'un .mlapp, qui est binaire et illisible hors de MATLAB.

%% Chargement des données
racine = fileparts(fileparts(mfilename('fullpath')));
addpath(racine, fullfile(racine, 'src'), fullfile(racine, 'utils'), ...
    fullfile(racine, 'eval', 'degradations'));
dossierCache = fullfile(racine, 'cache');

S = load(fullfile(dossierCache, 'index_base.mat'), 'INDEX');
etat.INDEX = S.INDEX;
etat.cleIndex = cle_index(S.INDEX.P);     % réglages avec lesquels l'index a été construit
n = numel(S.INDEX.noms);
etat.noms = S.INDEX.noms;
etat.titres = etat.noms;
etat.artistes = repmat({''}, n, 1);
etat.genres = repmat({''}, n, 1);
if isfile(fullfile(dossierCache, 'base.mat'))
    B = load(fullfile(dossierCache, 'base.mat'), 'base');
    etat.titres = cellstr(B.base.titre);
    etat.artistes = cellstr(B.base.artiste);
    etat.genres = cellstr(B.base.genre);
    etat.noms = cellstr(B.base.artiste + " – " + B.base.titre);
end
% Quelques titres de la FMA contiennent « &amp; » au lieu de « & »
etat.noms = strrep(etat.noms, '&amp;', '&');
etat.artistes = strrep(etat.artistes, '&amp;', '&');
etat.titres = strrep(etat.titres, '&amp;', '&');
etat.fichierSignaux = fullfile(dossierCache, 'signaux_base.mat');
etat.signaux = {};          % chargés seulement si on en a besoin (184 Mo)
etat.y = [];                % la requête, à 8 kHz, sans bruit
etat.source = '';
etat.vrai = 0;              % le bon morceau, quand on le connaît
etat.t0 = NaN;
etat.enreg = [];
etat.minuteur = [];
etat.historique = cell(0, 4);
Fe_micro = 44100;

P0 = parametres('Tq', 5);   % les réglages du rapport

% Couleurs : fond sombre et un seul vert, façon écran d'oscilloscope
C.fond    = [17 19 21] / 255;
C.panneau = [26 29 33] / 255;
C.ecran   = [8 9 10] / 255;      % fond des graphes
C.grille  = [42 48 54] / 255;
C.texte   = [216 221 226] / 255;
C.doux    = [125 134 143] / 255; % texte secondaire
C.accent  = [46 240 122] / 255;  % vert : morceau trouvé
C.gris    = [200 205 210] / 255; % morceau inconnu
C.blanc   = [248 248 248] / 255; % confusion
C.champ   = [14 16 18] / 255;
C.bouton  = [38 42 47] / 255;
C.cmap = interp1([0; 0.55; 1], [C.ecran; 0 60/255 25/255; C.accent], linspace(0, 1, 256)');

if ispc
    F.mono = 'Consolas';  F.sans = 'Segoe UI';
elseif ismac
    F.mono = 'Menlo';  F.sans = 'Helvetica Neue';
else
    F.mono = 'DejaVu Sans Mono';  F.sans = 'DejaVu Sans';
end

%% Fenêtre
fig = uifigure('Name', 'Reconnaissance musicale par empreintes', 'Theme', 'dark', ...
    'Position', [40 40 1440 880], 'Color', C.fond, 'CloseRequestFcn', @fermer, ...
    'WindowState', 'maximized');
% Style des graphes. On le met en « valeurs par défaut » de la fenêtre, car
% stem, barh ou imagesc remettent les axes à zéro à chaque tracé.
set(fig, 'DefaultAxesColor', C.ecran, 'DefaultAxesXColor', C.doux, 'DefaultAxesYColor', C.doux, ...
    'DefaultAxesGridColor', C.grille, 'DefaultAxesGridAlpha', 1, 'DefaultAxesMinorGridColor', C.grille, ...
    'DefaultAxesXGrid', 'on', 'DefaultAxesYGrid', 'on', 'DefaultAxesBox', 'on', ...
    'DefaultAxesLineWidth', 0.5, 'DefaultAxesTickDir', 'in', 'DefaultAxesTickLength', [0.004 0.004], ...
    'DefaultAxesFontName', F.mono, 'DefaultAxesFontSize', 10, ...
    'DefaultAxesTitleFontWeight', 'normal', 'DefaultAxesTitleFontSizeMultiplier', 1.05, ...
    'DefaultAxesLabelFontSizeMultiplier', 1, 'DefaultTextColor', C.texte, ...
    'DefaultTextFontName', F.mono, 'DefaultColorbarColor', C.doux, ...
    'DefaultColorbarFontName', F.mono, 'DefaultColorbarBox', 'off');
page = uigridlayout(fig, [3 1], 'RowHeight', {46, '1x', 22}, 'Padding', [0 0 0 0], ...
    'RowSpacing', 0, 'BackgroundColor', C.fond);

% Bandeau du haut
bandeau = uigridlayout(page, [2 2], 'ColumnWidth', {'1x', 'fit'}, 'RowHeight', {'1x', '1x'}, ...
    'Padding', [14 4 14 4], 'RowSpacing', 0, 'BackgroundColor', C.panneau);
uilabel(bandeau, 'Text', 'RECONNAISSANCE MUSICALE PAR EMPREINTES', ...
    'FontSize', 14, 'FontWeight', 'bold', 'FontColor', C.texte);
lblIndexHaut = uilabel(bandeau, 'Text', '', 'FontSize', 11, 'FontColor', C.doux, ...
    'HorizontalAlignment', 'right');
lblIndexHaut.Layout.Row = [1 2];  lblIndexHaut.Layout.Column = 2;
l = uilabel(bandeau, 'Text', 'Fe 8 kHz  |  TFCT Hann  |  constellation > paires > index inversé > vote sur δ', ...
    'FontSize', 11, 'FontColor', C.doux);
l.Layout.Row = 2;  l.Layout.Column = 1;

corps = uigridlayout(page, [1 2], 'ColumnWidth', {320, '1x'}, 'Padding', [8 8 8 6], ...
    'ColumnSpacing', 8, 'BackgroundColor', C.fond);

%% Colonne de gauche : les commandes
gauche = uigridlayout(corps, [3 1], 'RowHeight', {'fit', 'fit', 'fit'}, ...
    'Padding', [0 0 0 0], 'RowSpacing', 6, 'BackgroundColor', C.fond, 'Scrollable', 'on');

% Choix de la requête
gReq = uigridlayout(panneau(gauche, 'ACQUISITION'), [9 2], ...
    'RowHeight', {'fit', 'fit', 34, 'fit', 'fit', 'fit', 'fit', 'fit', 'fit'}, ...
    'ColumnWidth', {'1x', '1x'}, 'RowSpacing', 4, 'Padding', [8 8 8 8], 'BackgroundColor', C.panneau);
[nomsMicro, idsMicro] = micros();
uilabel(gReq, 'Text', 'ENTRÉE', 'FontColor', C.doux);
ddMicro = uidropdown(gReq, 'Items', nomsMicro, 'ItemsData', idsMicro);
bMicro = uibutton(gReq, 'Text', 'Enregistrer au micro', 'FontWeight', 'bold', ...
    'ButtonPushedFcn', @enregistrer);
bMicro.Layout.Column = [1 2];
jauge = uigauge(gReq, 'linear', 'Limits', [0 P0.Tq], 'Value', 0, 'MajorTicks', 0:P0.Tq, ...
    'MinorTicks', [], 'ScaleColors', C.grille, 'ScaleColorLimits', [0 P0.Tq], ...
    'FontSize', 9, 'FontColor', C.doux, 'BackgroundColor', C.panneau);
jauge.Layout.Column = [1 2];
uilabel(gReq, 'Text', 'BASE', 'FontColor', C.doux);
spDebut = uispinner(gReq, 'Limits', [0 25], 'Value', 10, 'Step', 0.5, ...
    'ValueDisplayFormat', 't0 = %.1f s');
ddMorceau = uidropdown(gReq, 'Items', compose('%d. %s', (1:n)', string(etat.noms)), 'ItemsData', 1:n);
ddMorceau.Layout.Column = [1 2];
b = uibutton(gReq, 'Text', 'Jouer le morceau (haut-parleurs)', 'ButtonPushedFcn', @jouer_morceau, ...
    'Tooltip', 'Pour tester au micro : lancer la lecture, puis « Enregistrer au micro ».');
b.Layout.Column = [1 2];
uibutton(gReq, 'Text', 'Extrait à t0', 'ButtonPushedFcn', @(~, ~) extrait_base(false));
uibutton(gReq, 'Text', 'Extrait aléatoire', 'ButtonPushedFcn', @(~, ~) extrait_base(true));
b = uibutton(gReq, 'Text', 'Fichier audio…', 'ButtonPushedFcn', @charger_fichier);
b.Layout.Column = [1 2];
uilabel(gReq, 'Text', 'DÉGRADATION', 'FontColor', C.doux);
ddBruit = uidropdown(gReq, 'Items', {'aucune', 'bruit blanc 10 dB', 'bruit blanc 5 dB', 'bruit blanc 0 dB'}, ...
    'ItemsData', [Inf 10 5 0]);

% Réglages (quand ils changent, on met à jour l'affichage)
gPar = uigridlayout(panneau(gauche, 'PARAMÈTRES'), [10 2], 'RowHeight', repmat({'fit'}, 1, 10), ...
    'ColumnWidth', {'1.2x', '1x'}, 'RowSpacing', 3, 'Padding', [8 8 8 8], 'BackgroundColor', C.panneau);
maj = @(~, ~) mettre_a_jour_reglages();
uilabel(gPar, 'Text', 'N      fenêtre');
ddN = uidropdown(gPar, 'Items', {'256', '512', '1024', '2048'}, 'ItemsData', [256 512 1024 2048], ...
    'Value', P0.N, 'ValueChangedFcn', maj);
lblInfoN = ligne_info(gPar);
uilabel(gPar, 'Text', 'm_v    ± trames');
spDm = uispinner(gPar, 'Limits', [1 8], 'Value', P0.dm, 'ValueChangedFcn', maj);
uilabel(gPar, 'Text', 'k_v    ± canaux');
spDk = uispinner(gPar, 'Limits', [1 15], 'Value', P0.dk, 'ValueChangedFcn', maj);
uilabel(gPar, 'Text', 'F      cibles/ancre');
spF = uispinner(gPar, 'Limits', [1 20], 'Value', P0.F, 'ValueChangedFcn', maj);
uilabel(gPar, 'Text', 'γf     regroupement');
ddGf = uidropdown(gPar, 'Items', {'1', '2', '4', '8'}, 'ItemsData', [1 2 4 8], ...
    'Value', P0.gamma_f, 'ValueChangedFcn', maj);
lblInfoGf = ligne_info(gPar);
uilabel(gPar, 'Text', 's_thr  seuil');
spSthr = uispinner(gPar, 'Limits', [1 500], 'Value', P0.s_thr, 'ValueChangedFcn', maj);
uilabel(gPar, 'Text', 'Tq     durée');
spTq = uispinner(gPar, 'Limits', [1 20], 'Value', P0.Tq, 'ValueDisplayFormat', '%.0f s', ...
    'ValueChangedFcn', maj);
lblEtatIndex = uilabel(gPar, 'Text', '', 'FontSize', 10, 'WordWrap', 'on');
lblEtatIndex.Layout.Column = [1 2];
b = uibutton(gPar, 'Text', 'Réglages du rapport', 'ButtonPushedFcn', @valeurs_defaut);
b.Layout.Column = [1 2];

% Boutons d'analyse
gId = uigridlayout(panneau(gauche, 'ANALYSE'), [2 3], 'RowHeight', {34, 'fit'}, 'RowSpacing', 4, ...
    'Padding', [8 8 8 8], 'BackgroundColor', C.panneau);
bIdent = uibutton(gId, 'Text', 'IDENTIFIER', 'FontWeight', 'bold', 'ButtonPushedFcn', @identifier_requete);
bIdent.Layout.Column = [1 3];
uibutton(gId, 'Text', 'Écouter', 'Tooltip', 'Écouter la requête (avec le bruit choisi)', ...
    'ButtonPushedFcn', @ecouter);
uibutton(gId, 'Text', 'Stop', 'Tooltip', 'Arrêter le son', 'ButtonPushedFcn', @(~, ~) clear('sound'));
uibutton(gId, 'Text', 'PNG', 'Tooltip', 'Enregistrer une capture de l''écran', ...
    'ButtonPushedFcn', @exporter);

%% Colonne de droite : résultat, journal et graphes
droite = uigridlayout(corps, [4 2], 'RowHeight', {'fit', 60, '2.2x', '1x'}, ...
    'ColumnWidth', {'1.15x', '1x'}, 'Padding', [0 0 0 0], 'RowSpacing', 6, 'ColumnSpacing', 8, ...
    'BackgroundColor', C.fond);
haut = uigridlayout(droite, [1 2], 'ColumnWidth', {'1x', 400}, 'Padding', [0 0 0 0], ...
    'ColumnSpacing', 8, 'BackgroundColor', C.fond);
haut.Layout.Column = [1 2];

% Le résultat : titre, sous-titre et 4 chiffres
gCarte = uigridlayout(panneau(haut, 'CORRESPONDANCE', 'normal'), [3 4], 'RowHeight', {'fit', 'fit', 'fit'}, ...
    'ColumnWidth', {'1.2x', '1x', '1x', '1x'}, 'Padding', [12 6 12 8], 'RowSpacing', 2, ...
    'BackgroundColor', C.panneau);
lblTitre = uilabel(gCarte, 'Text', 'EN ATTENTE', 'FontSize', 22, 'FontWeight', 'bold', 'FontColor', C.texte);
lblTitre.Layout.Column = [1 4];
lblSous = uilabel(gCarte, 'Text', 'Acquisition au micro, extrait de la base ou fichier, puis IDENTIFIER.', ...
    'FontSize', 12, 'FontColor', C.doux, 'WordWrap', 'on');
lblSous.Layout.Column = [1 4];
legendes = {'score', 'position trouvée', 'clés dans la requête', 'temps d''identification'};
tuiles = gobjects(4, 2);   % (:,1) la valeur, (:,2) sa légende
for i = 1:4
    g = uigridlayout(gCarte, [2 1], 'RowHeight', {'fit', 'fit'}, 'Padding', [0 4 0 0], ...
        'RowSpacing', 0, 'BackgroundColor', C.panneau);
    tuiles(i, 1) = uilabel(g, 'Text', '–', 'FontSize', 18, 'FontWeight', 'bold', 'FontColor', C.texte);
    tuiles(i, 2) = uilabel(g, 'Text', legendes{i}, 'FontSize', 10, 'FontColor', C.doux);
end

% Journal des essais
gHist = uigridlayout(panneau(haut, 'JOURNAL'), [1 1], 'Padding', [2 2 2 2], 'BackgroundColor', C.panneau);
tabHist = uitable(gHist, 'ColumnName', {'REQUÊTE', 'RÉPONSE', 'SCORE', 'VERDICT'}, ...
    'ColumnWidth', {90, 115, 60, 'auto'}, 'RowName', {}, 'FontSize', 10, 'Data', cell(0, 4), ...
    'BackgroundColor', [C.champ; C.panneau], 'ForegroundColor', C.texte);

axOnde = uiaxes(droite);  axOnde.Layout.Column = [1 2];
axSpec = uiaxes(droite);  axSpec.Layout.Column = [1 2];
axDelta = uiaxes(droite);
axScores = uiaxes(droite);
for ax = [axOnde, axSpec, axDelta, axScores]
    ax.Toolbar.Visible = 'off';
    disableDefaultInteractivity(ax);
end
axes_vides();

% Barre d'état en bas
barre = uigridlayout(page, [1 1], 'Padding', [10 0 10 0], 'BackgroundColor', C.panneau);
lblEtat = uilabel(barre, 'Text', '', 'FontSize', 10, 'FontColor', C.doux);

% Polices et couleurs : sans empattement pour le texte, chasse fixe pour les valeurs
set(findall(fig, 'Type', 'uilabel'), 'FontName', F.sans);
set([findall(bandeau, 'Type', 'uilabel'); findall(gPar, 'Type', 'uilabel'); tuiles(:); ...
    lblTitre; lblEtat], 'FontName', F.mono);
set(findall(fig, 'Type', 'uibutton'), 'BackgroundColor', C.bouton, 'FontColor', C.texte, ...
    'FontName', F.sans, 'FontSize', 12);
set(bIdent, 'BackgroundColor', C.accent, 'FontColor', C.ecran, 'FontName', F.mono, 'FontSize', 14);
set([findall(fig, 'Type', 'uidropdown'); findall(fig, 'Type', 'uispinner')], ...
    'BackgroundColor', C.champ, 'FontColor', C.texte, 'FontName', F.mono, 'FontSize', 11);
tabHist.FontName = F.mono;

mettre_a_jour_reglages();
statut(sprintf('Prêt. Index chargé : %d morceaux, %s entrées.', n, milliers(numel(etat.INDEX.cle))));


%% Fonctions de l'interface (elles voient les variables ci-dessus)

    function P = reglages()
        P = parametres('N', ddN.Value, 'dm', spDm.Value, 'dk', spDk.Value, ...
            'F', spF.Value, 'gamma_f', ddGf.Value, 's_thr', spSthr.Value, 'Tq', spTq.Value);
    end

    function statut(msg)
        lblEtat.Text = msg;
        drawnow;
    end

    function mettre_a_jour_reglages()
        % Petites infos sous les réglages, et l'index est-il encore bon ?
        P = reglages();
        lblInfoN.Text = sprintf('Tw = %s ms   Δf = %s Hz   %s trames/s', fr(1000 * P.N / P.Fe, '%.0f'), ...
            fr(1.44 * P.Fe / P.N, '%.1f'), fr(P.Fe / P.H, '%.1f'));
        lblInfoGf.Text = sprintf('M = %s clés possibles', milliers(P.M));
        jauge.Limits = [0 P.Tq];
        jauge.MajorTicks = 0:max(1, round(P.Tq / 5)):P.Tq;
        jauge.ScaleColorLimits = [0 P.Tq];
        if isequal(cle_index(P), etat.cleIndex)
            lblEtatIndex.Text = sprintf('Index à jour : %s entrées.', milliers(numel(etat.INDEX.cle)));
            lblEtatIndex.FontColor = C.accent;
        else
            lblEtatIndex.Text = 'Index à reconstruire : il le sera à la prochaine identification (quelques secondes).';
            lblEtatIndex.FontColor = C.gris;
        end
        I = etat.INDEX.P;
        lblIndexHaut.Text = {sprintf('%d morceaux · %s entrées', n, milliers(numel(etat.INDEX.cle))), ...
            sprintf('N = %d · ±%d × ±%d · F = %d · γf = %d', I.N, I.dm, I.dk, I.F, I.gamma_f)};
    end

    function valeurs_defaut(~, ~)
        ddN.Value = P0.N;  spDm.Value = P0.dm;  spDk.Value = P0.dk;  spF.Value = P0.F;
        ddGf.Value = P0.gamma_f;  spSthr.Value = P0.s_thr;  spTq.Value = P0.Tq;
        mettre_a_jour_reglages();
        statut('Réglages du rapport : N = 1024, ±3 × ±5, F = 10, γf = 1, s_thr = 35, Tq = 5 s.');
    end

    function ok = charger_signaux()
        % Charge les signaux de la base la première fois qu'on en a besoin.
        ok = ~isempty(etat.signaux);
        if ok, return; end
        if ~isfile(etat.fichierSignaux)
            uialert(fig, sprintf(['cache/signaux_base.mat est introuvable.\n' ...
                'Il sert à prendre un extrait de la base et à reconstruire l''index.']), 'Fichier manquant');
            return;
        end
        d = uiprogressdlg(fig, 'Title', 'Chargement', 'Message', ...
            'Chargement des signaux de la base (184 Mo)…', 'Indeterminate', 'on');
        T = load(etat.fichierSignaux, 'signauxBase');
        etat.signaux = T.signauxBase;
        close(d);
        ok = true;
    end

    function ok = index_a_jour(P)
        % Reconstruit l'index si N, le voisinage, F ou γf ont changé.
        ok = true;
        if isequal(cle_index(P), etat.cleIndex), return; end
        if ~charger_signaux(), ok = false; return; end
        d = uiprogressdlg(fig, 'Title', 'Index', 'Message', sprintf( ...
            'Reconstruction de l''index : N = %d, ±%d × ±%d, F = %d, γf = %d…', ...
            P.N, P.dm, P.dk, P.F, P.gamma_f), 'Indeterminate', 'on');
        tic;
        etat.INDEX = construire_index(etat.signaux, P, etat.INDEX.noms);
        etat.cleIndex = cle_index(P);
        close(d);
        mettre_a_jour_reglages();
        msg = sprintf('Index reconstruit en %s s : %s entrées.', fr(toc, '%.1f'), milliers(numel(etat.INDEX.cle)));
        if P.s_thr == P0.s_thr && ~isequal(cle_index(P), cle_index(P0))
            msg = [msg ' Attention : s_thr = 35 a été calibré pour les réglages du rapport.'];
        end
        statut(msg);
    end

    function definir_requete(y, source, court, vrai, t0)
        % source : description complète ; court : nom pour le journal.
        etat.y = y(:);  etat.source = court;  etat.vrai = vrai;  etat.t0 = t0;
        lblTitre.Text = 'Requête prête';
        lblTitre.FontColor = C.texte;
        lblSous.Text = sprintf('%s (%s s). Cliquez sur « Identifier ».', source, fr(numel(y) / P0.Fe, '%.1f'));
        tracer_onde(etat.y, P0.Fe);
        statut(['Requête : ' source]);
    end

    function extrait_base(auHasard)
        if ~charger_signaux(), return; end
        P = reglages();
        if auHasard
            ddMorceau.Value = randi(numel(etat.signaux));
        end
        x = etat.signaux{ddMorceau.Value};
        nq = round(P.Tq * P.Fe);
        if numel(x) <= nq
            uialert(fig, 'Le morceau est plus court que Tq.', 'Extrait impossible');
            return;
        end
        if auHasard
            debut = randi(numel(x) - nq);    % en échantillons : pas aligné sur les trames
            spDebut.Value = min(spDebut.Limits(2), round((debut - 1) / P.Fe * 10) / 10);
        else
            debut = min(round(spDebut.Value * P.Fe) + 1, numel(x) - nq);
        end
        t0 = (debut - 1) / P.Fe;
        definir_requete(x(debut:debut + nq - 1), ...
            sprintf('Extrait de « %s » à %s s', etat.noms{ddMorceau.Value}, fr(t0, '%.2f')), ...
            sprintf('extrait n° %d', ddMorceau.Value), ddMorceau.Value, t0);
    end

    function jouer_morceau(~, ~)
        % Joue le morceau choisi sur les haut-parleurs, pour le capter au micro.
        if ~charger_signaux(), return; end
        x = etat.signaux{ddMorceau.Value};
        clear('sound');
        sound(0.9 * x / max(abs(x) + eps), P0.Fe);
        statut(sprintf('Lecture de « %s ». Cliquez sur « Enregistrer au micro » ; « Stop » arrête le son.', ...
            etat.noms{ddMorceau.Value}));
    end

    function charger_fichier(~, ~)
        [nom, chemin] = uigetfile({'*.wav;*.mp3;*.m4a;*.flac;*.ogg', 'Fichiers audio'}, ...
            'Choisir un fichier audio');
        figure(fig);
        if isequal(nom, 0), return; end
        try
            y = pretraitement(fullfile(chemin, nom), P0);
        catch err
            uialert(fig, err.message, 'Lecture impossible');
            return;
        end
        P = reglages();
        nq = round(P.Tq * P.Fe);
        debut = min(round(spDebut.Value * P.Fe) + 1, max(1, numel(y) - nq));
        y = y(debut:min(end, debut + nq - 1));
        definir_requete(y, sprintf('Fichier « %s » à partir de %s s', nom, fr((debut - 1) / P.Fe, '%.1f')), ...
            raccourcir(nom, 14), 0, NaN);
    end

    function enregistrer(~, ~)
        % Lance l'enregistrement ; un minuteur l'arrête au bout de Tq secondes.
        if ~isempty(etat.enreg), return; end
        P = reglages();
        try
            etat.enreg = audiorecorder(Fe_micro, 16, 1, ddMicro.Value);
            record(etat.enreg);
        catch err
            etat.enreg = [];
            uialert(fig, ['Micro indisponible : ' err.message], 'Enregistrement impossible');
            return;
        end
        bMicro.Enable = 'off';  bIdent.Enable = 'off';
        jauge.Value = 0;
        t_debut = tic;
        etat.minuteur = timer('Period', 0.1, 'ExecutionMode', 'fixedRate', ...
            'TimerFcn', @(~, ~) pendant_enregistrement(t_debut, P.Tq));
        start(etat.minuteur);
    end

    function pendant_enregistrement(t_debut, Tq)
        % Appelée toutes les 0,1 s : fait avancer la jauge, puis termine.
        if ~isvalid(fig), return; end
        ecoule = toc(t_debut);
        if ecoule < Tq
            jauge.Value = ecoule;
            bMicro.Text = sprintf('Enregistrement… %s s', fr(Tq - ecoule, '%.1f'));
            return;
        end
        stop(etat.minuteur);  delete(etat.minuteur);  etat.minuteur = [];
        stop(etat.enreg);
        y = getaudiodata(etat.enreg);
        etat.enreg = [];
        jauge.Value = Tq;
        bMicro.Text = 'Enregistrer au micro';  bMicro.Enable = 'on';  bIdent.Enable = 'on';
        definir_requete(pretraitement(y, P0, Fe_micro), 'Enregistrement au micro', 'micro', 0, NaN);
        identifier_requete();
    end

    function y = requete_degradee(P)
        % La requête coupée à Tq secondes, avec le bruit choisi.
        y = etat.y(1:min(end, round(P.Tq * P.Fe)));
        if isfinite(ddBruit.Value)
            y = ajouter_bruit(y, ddBruit.Value);
        end
    end

    function ecouter(~, ~)
        if isempty(etat.y), return; end
        y = requete_degradee(reglages());
        sound(y / max(abs(y) + eps), P0.Fe);
    end

    function identifier_requete(~, ~)
        if isempty(etat.y)
            uialert(fig, 'Choisissez d''abord une requête : micro, extrait ou fichier.', 'Pas de requête');
            return;
        end
        P = reglages();
        if ~index_a_jour(P), return; end
        y = requete_degradee(P);
        tic;
        R = identifier(y, etat.INDEX, P);
        afficher(R, P, y, toc);
    end

    function afficher(R, P, y, t)
        % --- Le résultat en texte
        bruit = '';
        if isfinite(ddBruit.Value), bruit = sprintf(' · bruit blanc à %g dB', ddBruit.Value); end
        if R.id > 0
            lblTitre.Text = etat.titres{R.id};
            details = etat.artistes{R.id};
            if ~isempty(etat.genres{R.id}), details = [details ' · ' etat.genres{R.id}]; end
            lblSous.Text = sprintf('%s · reconnu sur %s s d''extrait%s', details, fr(numel(y) / P.Fe, '%.0f'), bruit);
            couleur = C.accent;  reponse = raccourcir(etat.titres{R.id}, 18);
        else
            lblTitre.Text = 'Morceau inconnu';
            lblSous.Text = sprintf('Aucun morceau ne dépasse le seuil. Meilleur candidat : %s (score %d)%s', ...
                etat.noms{R.id_max}, R.score, bruit);
            couleur = C.gris;  reponse = 'inconnu';
        end
        verdict = '–';
        if etat.vrai > 0           % on connaît la bonne réponse : on la compare
            if R.id == etat.vrai
                verdict = 'bonne réponse';
            elseif R.id == 0
                verdict = 'non-détection';
            else
                verdict = 'confusion';  couleur = C.blanc;
            end
            lblSous.Text = sprintf('%s\nVérité : %s à %s s → %s', lblSous.Text, etat.noms{etat.vrai}, ...
                fr(etat.t0, '%.2f'), verdict);
        end
        lblTitre.FontColor = couleur;
        tuiles(1, 1).Text = sprintf('%d', R.score);
        tuiles(1, 1).FontColor = couleur;
        tuiles(1, 2).Text = sprintf('score (seuil %d)', P.s_thr);
        tuiles(2, 1).Text = sprintf('%s s', fr(R.delta * P.H / P.Fe, '%.2f'));
        tuiles(3, 1).Text = milliers(R.nCles);
        tuiles(4, 1).Text = sprintf('%s ms', fr(1000 * t, '%.0f'));

        % --- Journal (le plus récent en haut)
        etat.historique = [{etat.source, reponse, R.score, verdict}; etat.historique];
        tabHist.Data = etat.historique;
        statut(sprintf('Identification en %s ms : %s, score %d.', fr(1000 * t, '%.0f'), reponse, R.score));

        % --- Signal, puis spectrogramme avec les pics
        tracer_onde(y, P.Fe);
        cla(axSpec);
        [K, M] = size(R.SdB);
        f = (0:K - 1) * P.Fe / P.Nfft;
        tt = ((0:M - 1) * P.H + P.N / 2) / P.Fe;      % centre de chaque trame
        imagesc(axSpec, tt, f / 1000, R.SdB);  axis(axSpec, 'xy');  hold(axSpec, 'on');
        colormap(axSpec, C.cmap);
        v = sort(R.SdB(:));
        clim(axSpec, [v(max(1, round(0.25 * end))), v(round(0.995 * end))]);
        cb = colorbar(axSpec);  cb.Label.String = 'dB';
        if ~isempty(R.pics)
            plot(axSpec, tt(R.pics(:, 1)), f(R.pics(:, 2)) / 1000, 'o', 'MarkerSize', 5, ...
                'MarkerFaceColor', 'none', 'MarkerEdgeColor', [1 1 1], 'LineWidth', 0.8);
        end
        hold(axSpec, 'off');
        duree = numel(y) / P.Fe;
        xlim(axSpec, [0 duree]);  ylim(axSpec, [0 P.Fe / 2000]);
        title(axSpec, sprintf('Spectrogramme et constellation : %d pics, %s pics/s', ...
            size(R.pics, 1), fr(size(R.pics, 1) / duree, '%.1f')));
        xlabel(axSpec, 'temps (s)');  ylabel(axSpec, 'fréquence (kHz)');

        % --- Histogramme des δ du meilleur candidat
        cla(axDelta);
        c = R.id_max;
        if ~isempty(R.app) && R.score > 0
            [u, ~, ic] = unique(R.app(R.app(:, 1) == c, 2));
            nVotes = accumarray(ic, 1);
            stem(axDelta, u, nVotes, 'Marker', 'none', 'LineWidth', 1.2, 'Color', couleur);
            hold(axDelta, 'on');
            yline(axDelta, P.s_thr, '--', sprintf('s_{thr} = %d', P.s_thr), 'Color', C.doux, ...
                'LabelHorizontalAlignment', 'left', 'FontSize', 10);
            % Le pic écrase tout le reste : on coupe l'axe un peu au-dessus du
            % seuil et des autres δ, et on écrit la hauteur du pic en haut.
            [nMax, iMax] = max(nVotes);
            autres = nVotes;  autres(iMax) = 0;
            yHaut = min(nMax * 1.15, max([P.s_thr * 1.5, max(autres) * 2, 10]));
            txt = sprintf('  %d votes à δ = %d (%s s)', nMax, u(iMax), fr(u(iMax) * P.H / P.Fe, '%.2f'));
            if nMax > yHaut, txt = ['\uparrow' txt]; end
            text(axDelta, u(iMax), min(nMax, yHaut), txt, 'VerticalAlignment', 'top', ...
                'FontSize', 10, 'Color', C.texte, 'Clipping', 'on');
            hold(axDelta, 'off');
            ylim(axDelta, [0, yHaut]);
            xlim(axDelta, [min(u) - 5, max(u) + 5]);
        end
        title(axDelta, sprintf('Histogramme des δ : %s', raccourcir(etat.titres{c}, 30)));
        xlabel(axDelta, 'δ = m_{réf} − m_{req} (trames)');  ylabel(axDelta, 'votes');

        % --- Les 10 meilleurs scores
        cla(axScores);
        [s, ordre] = sort(R.scores, 'descend');
        nAff = min(10, numel(s));
        s = s(1:nAff);  ordre = ordre(1:nAff);
        barres = barh(axScores, flipud(s), 0.7, 'FaceColor', 'flat', 'EdgeColor', 'none');
        barres.CData = repmat([0.33 0.37 0.41], nAff, 1);
        if R.id > 0, barres.CData(end, :) = C.accent; end
        hold(axScores, 'on');
        xline(axScores, P.s_thr, '--', 's_{thr}', 'Color', C.doux, 'FontSize', 10, ...
            'LabelOrientation', 'horizontal', 'LabelVerticalAlignment', 'bottom');
        hold(axScores, 'off');
        axScores.YTick = 1:nAff;
        axScores.YTickLabel = cellfun(@(z) raccourcir(z, 26), etat.titres(flipud(ordre)), 'UniformOutput', false);
        axScores.XScale = 'log';
        xlim(axScores, [0.8, max([s; P.s_thr]) * 1.6]);
        title(axScores, '10 meilleurs scores');
        xlabel(axScores, 'score (échelle log)');
    end

    function tracer_onde(y, Fe)
        cla(axOnde);
        plot(axOnde, (0:numel(y) - 1) / Fe, y, 'Color', C.accent, 'LineWidth', 0.5);
        a = max(abs(y)) + eps;
        xlim(axOnde, [0, numel(y) / Fe]);  ylim(axOnde, [-a a] * 1.1);
        axOnde.YTick = [];  axOnde.XTickLabel = {};
        title(axOnde, 'Signal de la requête (8 kHz)');
    end

    function axes_vides()
        % Titres des graphes avant la première identification.
        title(axOnde, 'Signal de la requête (8 kHz)');
        axOnde.YTick = [];  axOnde.XTickLabel = {};
        title(axSpec, 'Spectrogramme et constellation');
        xlabel(axSpec, 'temps (s)');  ylabel(axSpec, 'fréquence (kHz)');
        title(axDelta, 'Histogramme des δ du meilleur candidat');
        xlabel(axDelta, 'δ (trames)');  ylabel(axDelta, 'votes');
        title(axScores, '10 meilleurs scores');
        xlabel(axScores, 'score');
    end

    function exporter(~, ~)
        [nom, chemin] = uiputfile('*.png', 'Exporter l''écran', 'interface.png');
        figure(fig);
        if isequal(nom, 0), return; end
        exportapp(fig, fullfile(chemin, nom));
        statut(['Écran exporté : ' fullfile(chemin, nom)]);
    end

    function p = panneau(parent, titre, graisse)
        if nargin < 3, graisse = 'bold'; end
        p = uipanel(parent, 'Title', titre, 'FontWeight', graisse, 'FontSize', 10, ...
            'BackgroundColor', C.panneau, 'ForegroundColor', C.doux, 'BorderType', 'line', ...
            'HighlightColor', C.grille, 'FontName', F.mono);
    end

    function l = ligne_info(parent)
        % Petite ligne grise sous un réglage.
        l = uilabel(parent, 'Text', '', 'FontSize', 10, 'FontColor', C.doux);
        l.Layout.Column = [1 2];
    end

    function fermer(~, ~)
        if ~isempty(etat.minuteur) && isvalid(etat.minuteur)
            stop(etat.minuteur);  delete(etat.minuteur);
        end
        if ~isempty(etat.enreg), stop(etat.enreg); end
        clear('sound');
        delete(fig);
    end
end

%% Petits outils

function c = cle_index(P)
% Les réglages dont dépend l'index : si l'un change, il faut le reconstruire.
c = [P.N, P.dm, P.dk, P.F, P.gamma_f, P.rho, P.marge_dB, P.Nb, P.f_min, P.f_max, P.dk_max, P.dt_min, P.dt_max];
end

function [noms, ids] = micros()
% Liste des micros disponibles (-1 = celui par défaut).
noms = {'Entrée par défaut'};  ids = -1;
try
    d = audiodevinfo;
    for e = d.input
        noms{end + 1} = e.Name; %#ok<AGROW>
        ids(end + 1) = e.ID; %#ok<AGROW>
    end
catch
end
end

function s = fr(x, format)
% Nombre écrit avec une virgule : 9.98 -> '9,98'
s = strrep(sprintf(format, x), '.', ',');
end

function s = milliers(n)
% 677171 -> '677 171'
s = regexprep(sprintf('%d', round(n)), '(\d)(?=(\d{3})+$)', '$1 ');
end

function s = raccourcir(s, n)
s = char(s);
if numel(s) > n
    s = [s(1:n - 1) '…'];
end
end
