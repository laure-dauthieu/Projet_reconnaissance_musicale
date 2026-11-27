function [E, pics, SdB] = empreintes_signal(x, P)
%EMPREINTES_SIGNAL  Étapes 2 à 4 : spectrogramme -> pics -> clés.
%   [E, pics, SdB] = empreintes_signal(x, P)    x déjà prétraité
%
%   L'index et les requêtes passent tous les deux par ici : ils subissent
%   donc exactement les mêmes traitements.

if nargin == 0, [E, pics, SdB] = demo(); return; end
if nargin < 2 || isempty(P), P = params_defaut(); end

SdB  = calcul_spectrogramme(x, P);
pics = detection_pics(SdB, P);
E    = generer_empreintes(pics, P);
end

function [E, pics, SdB] = demo()
P = params_defaut();
[E, pics, SdB] = empreintes_signal(morceau_synthetique(8, P.Fe, 1), P);
fprintf('empreintes_signal : %d trames -> %d pics -> %d clés\n', size(SdB, 2), size(pics, 1), size(E, 1));
end

function P = params_defaut()
% Pour lancer la fonction seule : on ajoute le projet au chemin.
racine = fileparts(fileparts(mfilename('fullpath')));
addpath(racine, fullfile(racine, 'src'), fullfile(racine, 'utils'));
P = parametres();
end
