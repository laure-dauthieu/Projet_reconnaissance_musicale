function sauver_figure(fig, nom, largeur_cm)
%SAUVER_FIGURE  Enregistre une figure dans figures/ en PDF et en PNG.
%   sauver_figure(fig, 'tbd_rsb')        ->  figures/tbd_rsb.pdf et .png
%   sauver_figure(fig, 'tbd_rsb', 8.8)   ->  idem, à 8,8 cm de large
%
%   On donne la largeur qu'aura la figure dans le rapport : comme ça elle y
%   est insérée sans être réduite, et le texte garde sa taille (8-9 pt).

if nargin >= 3 && ~isempty(largeur_cm)
    fig.Units = 'centimeters';
    pos = fig.Position;
    fig.Position = [pos(1:2), largeur_cm, largeur_cm * pos(4) / pos(3)];
    drawnow;  pause(0.5);  drawnow;   % laisser MATLAB finir la mise en page avant l'export
end
racine = fileparts(fileparts(mfilename('fullpath')));
dossier = fullfile(racine, 'figures');
if ~exist(dossier, 'dir'), mkdir(dossier); end
exportgraphics(fig, fullfile(dossier, [nom '.pdf']), 'ContentType', 'vector');
exportgraphics(fig, fullfile(dossier, [nom '.png']), 'Resolution', 150);
end
