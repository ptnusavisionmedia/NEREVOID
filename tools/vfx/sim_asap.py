"""Simulasi asap dan api Mantaflow, dirender Cycles menjadi bingkai RGBA.
  blender -b --factory-startup --python tools/vfx/sim_asap.py -- <folder kerja> <folder render> [nama ...]"""
import bpy, os, sys, math, shutil
from mathutils import Vector

ARG = sys.argv[sys.argv.index("--") + 1:]
KERJA, RENDER = ARG[0], ARG[1]
PILIH = ARG[2:]

# lama: bingkai simulasi; ambil: bingkai yang dirender; gaya: suhu/daya apung, sumber, pusaran
RESEP = {
    "asap": dict(lama=64, ambil=16, mulai=5, res=96, api=False, daya=0.35, suhu=0.6, pusar=0.22, henti=5, sumber=0.30, laju=(0, 0, 0.9), rapat=8.0, urai=70),
    "uap": dict(lama=56, ambil=16, mulai=6, res=96, api=False, daya=0.8, suhu=1.2, pusar=0.45, henti=16, sumber=0.17, laju=(0, 0, 3.2), rapat=5.5, urai=34),
    "debu": dict(lama=44, ambil=8, mulai=4, res=96, api=False, daya=-0.10, suhu=0.0, pusar=0.10, henti=4, sumber=0.24, laju=(0, 0, 2.2), rapat=8.5, urai=60),
    "ledak": dict(lama=46, ambil=16, mulai=3, res=112, api=True, daya=1.0, suhu=2.4, pusar=0.5, henti=6, sumber=0.34, laju=(0, 0, 1.2), rapat=20.0, urai=60),
}


def bersih():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    try:
        p = bpy.context.preferences.addons["cycles"].preferences
        for jenis in ("OPTIX", "CUDA"):
            try:
                p.compute_device_type = jenis
                break
            except TypeError:
                continue
        p.get_devices()
        for d in p.devices:
            d.use = d.type != "CPU"
        s.cycles.device = "GPU"
    except Exception as e:
        print("CPU", e)
    s.cycles.samples = 48
    s.cycles.use_denoising = True
    s.cycles.volume_bounces = 2
    s.render.film_transparent = True
    s.render.resolution_x = s.render.resolution_y = 256
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.render.image_settings.color_depth = "16"
    s.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("W")
    s.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (1, 1, 1, 1)
    bg.inputs[1].default_value = 0.35
    return s


def render(nama, r, lintasan=None):
    """Ledakan dirender dua kali: asap tanpa nyala untuk atlas berlampu, nyala tanpa lampu untuk atlas tambah."""
    if r["api"] and lintasan is None:
        render(nama, r, "asap")
        return render(nama, r, "nyala")
    s = bpy.context.scene
    pv = next(n for n in bpy.data.materials["vol"].node_tree.nodes if n.type == "PRINCIPLED_VOLUME")
    if lintasan == "asap":
        for n in bpy.data.materials["vol"].node_tree.nodes:
            if n.type == "MATH":
                n.inputs[1].default_value = 0.0
        pv.inputs["Color"].default_value = (0.8, 0.8, 0.8, 1)
    elif lintasan == "nyala":
        for n in bpy.data.materials["vol"].node_tree.nodes:
            if n.type == "MATH":
                n.inputs[1].default_value = 16.0
        for n in s.world.node_tree.nodes:
            if n.type == "BACKGROUND":
                n.inputs[1].default_value = 0.0
        for l in bpy.data.lights:
            l.energy = 0.0
    s.render.image_settings.file_format = "OPEN_EXR"          # nyala tanpa alfa hilang di PNG
    s.render.image_settings.color_mode = "RGBA"
    s.render.image_settings.color_depth = "16"
    os.makedirs(RENDER, exist_ok=True)
    for i in range(r["ambil"]):
        f = i / (r["ambil"] - 1)
        s.frame_set(int(round(r["mulai"] + (r["lama"] - r["mulai"]) * f ** 1.25)))
        pv.inputs["Density"].default_value = r["rapat"] * (1.0 - 0.72 * f)      # menipis merata, bukan memudar datar
        s.render.filepath = os.path.join(RENDER, "%s_%02d.exr" % (nama + ("asap" if lintasan == "asap" else ""), i))
        bpy.ops.render.render(write_still=True)


def buat(nama, r):
    if os.environ.get("RENDER_SAJA"):
        bpy.ops.wm.open_mainfile(filepath=os.path.join(KERJA, "sim_" + nama + ".blend"))
        return render(nama, r)
    s = bersih()
    s.frame_start, s.frame_end = 1, r["lama"]
    bpy.ops.mesh.primitive_cube_add(size=4, location=(0, 0, 0))
    dom = bpy.context.object
    dom.name = "domain_" + nama
    m = dom.modifiers.new("Fluid", "FLUID")
    m.fluid_type = "DOMAIN"
    d = m.domain_settings
    d.domain_type = "GAS"
    d.resolution_max = r["res"]
    d.cache_type = "ALL"
    d.cache_directory = os.path.join(KERJA, "cache_" + nama)
    d.cache_frame_start, d.cache_frame_end = 1, r["lama"]
    shutil.rmtree(d.cache_directory, ignore_errors=True)
    d.alpha, d.beta = r["daya"], r["suhu"]
    d.vorticity = r["pusar"]
    d.use_dissolve_smoke = True
    d.dissolve_speed = r["urai"]
    d.use_noise = True
    d.noise_scale = 2
    d.noise_strength = 1.4
    d.time_scale = 1.0
    if r["api"]:
        d.burning_rate = 0.9
        d.flame_smoke = 1.6
        d.flame_vorticity = 0.6
    z0 = -1.55 if nama == "uap" else (-0.9 if nama == "debu" else -0.35)
    for i in range(1 if nama == "uap" else 5):
        a = i * 2.4
        o = 0.0 if nama == "uap" else 0.20
        bpy.ops.mesh.primitive_ico_sphere_add(radius=r["sumber"] * (1.0 - 0.09 * i), subdivisions=3, location=(o * math.cos(a), o * math.sin(a), z0 + 0.10 * (i % 3)))
        f = bpy.context.object
        fm = f.modifiers.new("Fluid", "FLUID")
        fm.fluid_type = "FLOW"
        fs = fm.flow_settings
        fs.flow_type = "BOTH" if r["api"] else "SMOKE"
        fs.flow_behavior = "INFLOW"
        fs.use_initial_velocity = True
        arah = Vector((math.cos(a) * 1.7, math.sin(a) * 1.7, 0)) if nama != "uap" else Vector((0, 0, 0))
        if nama == "debu":
            arah *= 1.3
        fs.velocity_coord = arah + Vector(r["laju"])
        fs.velocity_random = 0.6
        fs.density = 1.0
        fs.temperature = 1.0
        if r["api"]:
            fs.fuel_amount = 1.5
        t = bpy.data.textures.new("n%d" % i, "CLOUDS")
        t.noise_scale = 0.22
        fs.use_texture = True
        fs.noise_texture = t
        fs.texture_size = 1.0
        fs.use_inflow = True
        fs.keyframe_insert("use_inflow", frame=1)
        fs.use_inflow = False
        fs.keyframe_insert("use_inflow", frame=r["henti"])
        f.hide_render = True
    mat = bpy.data.materials.new("vol")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    pv = nt.nodes.new("ShaderNodeVolumePrincipled")
    pv.inputs["Color"].default_value = (0.86, 0.86, 0.86, 1) if not r["api"] else (0.35, 0.34, 0.33, 1)
    pv.inputs["Density"].default_value = r["rapat"]
    pv.inputs["Anisotropy"].default_value = 0.2
    if r["api"]:
        # suhu api menjadi warna hitam-tubuh lewat ramp agar inti tidak putih rata
        at = nt.nodes.new("ShaderNodeAttribute")
        at.attribute_name = "flame"
        rp = nt.nodes.new("ShaderNodeValToRGB")
        e = rp.color_ramp.elements
        e[0].position, e[0].color = 0.02, (0, 0, 0, 1)
        e[1].position, e[1].color = 1.0, (1.0, 0.72, 0.33, 1)
        for pos, w in ((0.18, (0.35, 0.03, 0.002, 1)), (0.5, (1.0, 0.22, 0.03, 1))):
            n = e.new(pos)
            n.color = w
        ml = nt.nodes.new("ShaderNodeMath")
        ml.operation = "MULTIPLY"
        ml.inputs[1].default_value = 16.0
        nt.links.new(at.outputs["Fac"], rp.inputs[0])
        nt.links.new(rp.outputs[0], pv.inputs["Emission Color"])
        nt.links.new(at.outputs["Fac"], ml.inputs[0])
        nt.links.new(ml.outputs[0], pv.inputs["Emission Strength"])
    nt.links.new(pv.outputs[0], out.inputs["Volume"])
    dom.data.materials.append(mat)
    for loc, e, uk in (((-3.5, -3.5, 5), 560, 2.0), ((4, -2, 1.5), 90, 3.0)):
        l = bpy.data.lights.new("L", "AREA")
        l.energy = e
        l.size = uk
        lo = bpy.data.objects.new("L", l)
        s.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    c = bpy.data.cameras.new("C")
    c.type = "ORTHO"
    c.ortho_scale = 4.0
    co = bpy.data.objects.new("C", c)
    s.collection.objects.link(co)
    co.location = (0, -10, 0)
    co.rotation_euler = (math.pi / 2, 0, 0)
    s.camera = co
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(KERJA, "sim_" + nama + ".blend"))
    bpy.context.view_layer.objects.active = dom
    dom.select_set(True)
    print("BAKE", nama, bpy.ops.fluid.bake_all(), flush=True)
    bpy.ops.wm.save_mainfile()
    render(nama, r)


if __name__ == "__main__":
    for n in PILIH or list(RESEP):
        buat(n, RESEP[n])
