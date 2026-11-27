function INDEX = construire_index(morceaux, P, noms)
%CONSTRUIRE_INDEX  Étape 5a : index inversé  clé -> (morceau, instant m1).
%   INDEX = construire_index(morceaux, P, noms)
%   construire_index()                            petite démo
%
%   morceaux : liste de fichiers audio, ou de signaux déjà prétraités.
%
%   Plutôt qu'un containers.Map (lent), on trie toutes les entrées par clé :
%     INDEX.cle, .id, .m1     les entrées, triées par clé
%     INDEX.ucle              les clés distinctes
%     INDEX.debut, .nb        où commence chaque clé et combien elle a d'entrées
%   (ismember ne renvoie qu'une entrée par clé, alors qu'il nous les faut toutes.)

if nargin == 0, INDEX = demo(); return; end
if nargin < 2 || isempty(P), P = params_defaut(); end

nM = numel(morceaux);
if nargin < 3
    noms = cell(nM, 1);
    for i = 1:nM
        if ischar(morceaux{i}) || isstring(morceaux{i})
            noms{i} = char(morceaux{i});
        else
            noms{i} = sprintf('morceau %d', i);
        end
    end
end

blocs = cell(nM, 1);
nTrames = zeros(nM, 1);
for i = 1:nM
    x = morceaux{i};
    if ischar(x) || isstring(x)
        x = pretraitement(x, P);
    end
    [E, ~, SdB] = empreintes_signal(x, P);
    nTrames(i) = size(SdB, 2);
    blocs{i} = [E, i * ones(size(E, 1), 1)];     % [cle, m1, id]
end

T = sortrows(vertcat(blocs{:}), 1);
INDEX.cle = uint32(T(:, 1));
INDEX.m1  = uint32(T(:, 2));
INDEX.id  = uint32(T(:, 3));

[INDEX.ucle, INDEX.debut] = unique(INDEX.cle, 'first');
INDEX.nb = diff([INDEX.debut; numel(INDEX.cle) + 1]);

INDEX.noms = noms(:);
INDEX.nTrames = nTrames;
INDEX.P = P;                  % pour identifier ensuite avec les mêmes réglages
end

function INDEX = demo()
P = params_defaut();
morceaux = arrayfun(@(g) morceau_synthetique(30, P.Fe, g), 1:3, 'UniformOutput', false);
INDEX = construire_index(morceaux, P, {'morceau A', 'morceau B', 'morceau C'});
fprintf('construire_index : 3 morceaux, %d entrées, %d clés distinctes\n', ...
    numel(INDEX.cle), numel(INDEX.ucle));
end

function P = params_defaut()
% Pour lancer la fonction seule : on ajoute le projet au chemin.
racine = fileparts(fileparts(mfilename('fullpath')));
addpath(racine, fullfile(racine, 'src'), fullfile(racine, 'utils'));
P = parametres();
end
