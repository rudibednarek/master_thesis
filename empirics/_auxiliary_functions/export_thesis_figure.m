function export_thesis_figure(fig_handle, figure_name)

% Export the manuscript-facing bitmap used by the LaTeX thesis.
% Production result folders contain only manifest-listed outputs.

set(fig_handle, 'Color', [1 1 1]);
set(fig_handle, 'Renderer', 'painters');
drawnow;

try
    exportgraphics(fig_handle, [figure_name '.png'], ...
        'Resolution', 300, 'BackgroundColor', 'white');
catch
    print(fig_handle, [figure_name '.png'], '-dpng', '-r300');
end

end
