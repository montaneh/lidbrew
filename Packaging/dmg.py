import os
app = os.path.abspath('build/LidBrew.app')
files = [app]
symlinks = {'Applications': '/Applications'}
icon_locations = {'LidBrew.app': (164, 199), 'Applications': (476, 199)}
background = os.path.abspath('build/installer.tiff')
icon = os.path.join(app, 'Contents/Resources/LidBrew.icns')
window_rect = ((200, 160), (640, 390))
icon_size = 106
text_size = 14
format = 'UDZO'
filesystem = 'HFS+'
default_view = 'icon-view'
show_toolbar = False
show_sidebar = False
