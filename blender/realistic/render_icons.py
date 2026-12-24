"""Renders one picture per shoe for the choice on the start card.
usage: render_icons.py"""
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
source = open(os.path.join(HERE, 'render_preview.py')).read()
# reuse the preview's light and camera, without the city and without its own render
source = source.replace("city = load('City')\nsc.collection.children.link(city)", "city = bpy.data.collections.new('empty')").replace("__name__ == '__main__'", 'False')
os.environ.update(CAM='0.95,-0.75,0.62,0,0,0', FOV='18')
sys.argv = ['render_preview.py', 'free', '', '64']
exec(source)
r.film_transparent = True
r.image_settings.color_mode = 'RGBA'
r.resolution_x = r.resolution_y = 320
for kind, z, size in (('Sneaker', 0, 1), ('Sandal', 0, 1), ('Boot', -.03, .88), ('Clog', 0, 1), ('Loafer', 0, 1), ('Heel', -.01, 1)):
    o = place('Shoe_' + kind, Matrix.Translation((0, 0, z)) @ Matrix.Rotation(-.9, 4, 'Z') @ Matrix.Scale(size, 4))
    bpy.context.view_layer.update()
    r.filepath = os.path.join(HERE, '../../Assets/Macet/Resources/Macet/Shoes', kind + '.png')
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(o)
