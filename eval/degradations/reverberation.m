function [yr, h] = reverberation(y, Fe0, T60, rs)
%REVERBERATION  Ajoute une réverbération de salle (simulée), de durée T60.
%   [yr, h] = reverberation(y, Fe0, T60)
%   [yr, h] = reverberation(y, Fe0, T60, rs)   rs : RandStream, pour refaire le même tirage
%
%   La réponse h est un bruit blanc qui décroît de 60 dB en T60 secondes, plus
%   le son direct en h(0). À T60 = 1 s, h dure 8000 échantillons, bien plus
%   qu'une fenêtre (N = 1024). yr a la même longueur et la même puissance que y.

if nargin < 4, rs = RandStream.getGlobalStream; end
L = round(T60 * Fe0);
t = (0:L-1)' / Fe0;
h = randn(rs, L, 1) .* exp(-6.91 * t / T60);
h(1) = max(abs(h)) * 2;                  % trajet direct
h = h / norm(h);

y = y(:);
yr = fftfilt(h, [y; zeros(L, 1)]);
yr = yr(1:numel(y));
yr = yr * sqrt(mean(y.^2) / mean(yr.^2));
end
