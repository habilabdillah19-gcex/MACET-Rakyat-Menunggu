"""The five junctions. All use one frame: x to the right, y ahead of the player, metres, and the convoy's lane at y = 0.
map: file with real road axes and footprints. angle, lane: turn that file into the frame (the newer files are in it already).
near: left and right edge of the street the player waits in. far: the same across the junction, and how far it
drifts to the side per metre. far_axis: the middle of the other carriageway. half: half the width of a carriageway.
Real axes are straightened and widened a little, so that all junctions play alike."""
JUNCTIONS = dict(
    thamrin=dict(map='thamrin_kebonsirih.json', angle=-4.3, lane=(-16.0, -8.3), seed=17, near=(-5, 15), far=(-5, 15), drift=.0752, far_axis=31.0, half=8.35, middle='garden',
                 road='Jl. M.H. Thamrin', ahead=('Tanah Abang', 'Jl. Kebon Sirih'), labels=(('Thamrin', -34, 23, 0), ('Kebon Sirih', 24, 50, 90)), estimate=1.0),
    senayan=dict(map='senayan.json', seed=23, near=(-5, 15), far=(-19, -1), drift=-.02, far_axis=28.0, half=7.6, middle='garden',
                 road='Jl. Jend. Sudirman', ahead=('Senayan', 'Jl. Pintu Satu'), labels=(('Sudirman', 34, 21, 0), ('Pintu Satu', -29, 52, 90)), estimate=1.0),
    simatupang=dict(map='simatupang.json', seed=31, near=(-5, 15), far=(-5, 15), drift=0, far_axis=52.0, half=7.6, middle='toll',
                    road='Jl. TB Simatupang', ahead=('Blok M', 'Jl. RS Fatmawati'), labels=(('TB Simatupang', -27, 13, 0), ('Fatmawati', 24, 60, 90)), estimate=.55),
    pancoran=dict(map='pancoran.json', seed=43, near=(-5, 15), far=(-9, 13), drift=.03, far_axis=66.0, half=7.6, middle='flyover',
                  road='Jl. Gatot Subroto', ahead=('Tebet', 'Jl. Prof. Supomo'), labels=(('Gatot Subroto', -28, 12, 0), ('Supomo', 20, 60, 90)), estimate=.8),
    harmoni=dict(map='harmoni.json', seed=59, near=(-5, 15), far=(-3, 11), drift=-.02, far_axis=38.0, half=7.6, middle='canal',
                 road='Jl. Veteran', ahead=('Kota', 'Jl. Hayam Wuruk'), labels=(('Veteran', 40, -11, 0), ('Hayam Wuruk', 20, 54, 90)), estimate=.45),
)
