"""The carp family: one soft fin on the back, a forked tail and rows of scales."""
import numpy as np

from fish_shapes import Fish, noise, paints, shelf, smooth

MODELS, kind = shelf()


@kind
def roach():
    """Sarki: silver with red fins and a red eye."""
    f = Fish("roach", paints(("e6e8da", "adb8b2"), ("5d8f92", "3e696f"), ("fdf8e4", "ded2b4"), ("e4583a", "b53d29"), iris=("e0432f", "a92d22")))
    f.body(top=[(0, .006), (.04, .042), (.10, .074), (.20, .118), (.36, .148), (.50, .126), (.65, .082), (.80, .044)],
           low=[(0, -.016), (.05, -.045), (.14, -.080), (.30, -.112), (.42, -.112), (.55, -.086), (.68, -.056), (.80, -.042)],
           wide=.52, stem=.80, blunt=.032, gill=(.20, .045, .006), tip=-.004)
    f.dorsal("sail", .36, .50, .135, back=.42, lean=.05, trail=.045, hollow=.08)
    f.dorsal("under", .58, .70, .092, back=.40, lean=.035, trail=.03, below=True)
    f.tail_fin(.140, fork=.52)
    f.limb("arm", (.232, -.050), (.240, -.078), .125, 0, 48)
    f.limb("hip", (.375, None), (.405, None), .098, 66, 18, rays=6, flap=.03)
    f.eye(.085, .020, .036, ahead=.40)
    f.zones(back=[(0, .030), (.12, .050), (.35, .070), (.60, .044), (.80, .016)], belly=[(0, -.034), (.16, -.066), (.40, -.076), (.62, -.046), (.80, -.026)])
    f.fins("sail", "back")
    f.fins("under tail arm hip")
    f.scales(where=lambda s: s.y > -.055, long=.036, high=.036)
    f.gloss([(.24, .086), (.38, .100), (.55, .074), (.74, .034)], .006)
    f.face(mouth=[(-.01, -.018), (.018, -.021), (.034, -.018), (.044, -.008)])
    return f


@kind
def bleak():
    """Salakka: slim and quick, with its mouth turned up to the flies."""
    f = Fish("bleak", paints(("eef1e4", "bccabf"), ("9dbf62", "6d9148"), ("fffbea", "e2dac0"), ("d6d8b2", "a9ad86"), iris=("f3d87a", "c4a24a")))
    f.body(top=[(0, .022), (.04, .040), (.12, .060), (.28, .078), (.45, .076), (.62, .056), (.82, .030)],
           low=[(0, .000), (.04, -.032), (.13, -.066), (.30, -.100), (.46, -.096), (.62, -.064), (.82, -.028)],
           wide=.56, stem=.82, blunt=.026, gill=(.185, .035, .005), tip=.012)
    f.dorsal("sail", .50, .60, .098, back=.40, lean=.045, trail=.035)
    f.dorsal("under", .56, .73, .088, back=.30, lean=.03, trail=.025, below=True, hollow=.20)
    f.tail_fin(.118, fork=.58)
    f.limb("arm", (.212, -.045), (.220, -.068), .120, 0, 36)
    f.limb("hip", (.400, None), (.425, None), .075, 60, 20, rays=5, flap=.03)
    f.eye(.075, .012, .038, ahead=.36)
    f.zones(back=[(0, .034), (.12, .040), (.35, .046), (.60, .028), (.82, .010)], belly=[(0, -.016), (.16, -.052), (.40, -.070), (.62, -.038), (.82, -.016)], soft=.008)
    f.fins("sail under tail arm hip")
    f.scales(where=lambda s: s.y > .0, long=.030, high=.028, thick=.0022)
    f.gloss([(.22, .024), (.42, .030), (.60, .016), (.80, .004)], .007)
    f.face(mouth=[(-.005, .006), (.014, -.002), (.030, -.010)], thick=.0026)
    return f


@kind
def tench():
    """Suutari: round fins, a thick tail and a small red eye."""
    f = Fish("tench", paints(("93a043", "6c7a30"), ("4f7038", "375229"), ("e3c566", "bb9a47"), ("5f7243", "465733"), iris=("e8552f", "b53c22")))
    f.body(top=[(0, .000), (.04, .040), (.12, .080), (.26, .126), (.40, .138), (.56, .118), (.70, .090), (.82, .076)],
           low=[(0, -.030), (.05, -.058), (.14, -.092), (.30, -.128), (.44, -.130), (.60, -.104), (.72, -.080), (.82, -.070)],
           wide=.60, stem=.82, blunt=.036, gill=(.20, .042, .006), tip=-.014)
    f.dorsal("sail", .40, .54, .120, back=.62, lean=.035, trail=.050, hollow=-.16, peak=.25, front=.72)
    f.dorsal("under", .62, .73, .092, back=.60, lean=.028, trail=.045, hollow=-.16, peak=.25, front=.72, below=True)
    f.tail_fin(.120, fork=-.14, blunt=.16, rays=11)
    f.limb("arm", (.235, -.052), (.245, -.088), .128, 5, 62, side=.80)
    f.limb("hip", (.385, None), (.420, None), .110, 74, 20, side=.80, flap=.03)
    f.eye(.092, .026, .027, ahead=.40)
    f.hose("whisker", [(.030, -.040, .040), (.040, -.056, .046), (.044, -.070, .056)], [.0045, .0036, .0020], "back", sides=5, steps=4, both=True)
    f.zones(back=[(0, .034), (.12, .052), (.35, .074), (.60, .058), (.82, .036)], belly=[(0, -.040), (.16, -.074), (.40, -.088), (.62, -.066), (.82, -.052)])
    f.fins("sail under tail arm hip")
    f.scales(where=lambda s: (s.y > -.07) & (noise(s.p, 9, 4) > -.25), long=.020, high=.020, thick=.0015)
    f.gloss([(.22, .086), (.38, .104), (.55, .088), (.76, .050)], .007)
    f.face(mouth=[(-.01, -.036), (.020, -.040), (.036, -.036), (.046, -.024)], thick=.0036)
    return f


@kind
def carp():
    """Karppi: a long sail on the back, whiskers and scales as big as coins."""
    f = Fish("carp", paints(("d39d4c", "a27334"), ("7f5f34", "5c4425"), ("f6dfa2", "d2b475"), ("b9683c", "8a4a2a"), iris=("f0b04a", "c0812e")))
    f.body(top=[(0, -.008), (.05, .046), (.13, .096), (.24, .156), (.35, .176), (.50, .150), (.66, .098), (.82, .052)],
           low=[(0, -.040), (.06, -.068), (.18, -.112), (.34, -.144), (.48, -.136), (.62, -.100), (.74, -.064), (.82, -.050)],
           wide=.58, stem=.82, blunt=.036, gill=(.225, .05, .008), tip=-.022)
    f.dorsal("sail", .335, .665, .118, back=.40, lean=.045, trail=.035, hollow=.30, rays=14)
    f.dorsal("under", .645, .725, .092, back=.45, lean=.030, trail=.03, below=True, rays=7)
    f.tail_fin(.142, fork=.42, blunt=.10)
    f.limb("arm", (.262, -.070), (.272, -.102), .125, 5, 54)
    f.limb("hip", (.365, None), (.400, None), .108, 70, 20, flap=.03)
    f.eye(.105, .024, .031, ahead=.40)
    for a, b in (((.022, -.046, .030), (.026, -.088, .040)), ((.040, -.050, .046), (.056, -.106, .066))):
        f.hose("w", [a, ((a[0] + b[0]) / 2 + .006, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2 - .008), b], [.0056, .0042, .0022], "fin", sides=5, steps=5, both=True)
    f.zones(back=[(0, .030), (.12, .062), (.35, .100), (.60, .066), (.82, .022)], belly=[(0, -.052), (.18, -.088), (.40, -.106), (.62, -.074), (.82, -.036)])
    f.fins("sail under tail arm hip")
    f.paint("back", lambda s: s.r < .40 + .16 * noise(s.p, 30, 2), on="sail")
    f.scales(long=.054, high=.056, thick=.0042, start=.235)
    f.gloss([(.25, .122), (.38, .138), (.55, .102), (.76, .046)], .007)
    f.face(mouth=[(-.01, -.044), (.018, -.050), (.034, -.046), (.046, -.032)], thick=.0036)
    return f


@kind
def bream():
    """Lahna: a high bronze plate with a small head and a long fin below."""
    f = Fish("bream", paints(("d2a75c", "a27b3f"), ("7f6b45", "5c4d33"), ("f6e6b8", "d2bb82"), ("736855", "524a3d"), iris=("f3cf72", "c29a45")))
    f.body(top=[(0, -.004), (.04, .036), (.10, .080), (.17, .146), (.26, .212), (.35, .232), (.47, .196), (.62, .118), (.74, .064), (.81, .044)],
           low=[(0, -.036), (.05, -.064), (.14, -.112), (.26, -.166), (.38, -.186), (.50, -.158), (.62, -.104), (.74, -.056), (.81, -.040)],
           wide=.34, stem=.81, blunt=.030, gill=(.20, .045, .006), tip=-.020)
    f.dorsal("sail", .41, .52, .158, back=.22, lean=.055, trail=.045, hollow=.12)
    f.dorsal("under", .49, .75, .108, back=.16, lean=.040, trail=.020, below=True, hollow=.34, rays=13)
    f.tail_fin(.140, fork=.50, low=.168, end=.975, low_end=1.0)
    f.limb("arm", (.232, -.062), (.242, -.092), .140, 0, 44)
    f.limb("hip", (.335, None), (.365, None), .112, 66, 22, flap=.03)
    f.eye(.090, .020, .034, ahead=.38)
    f.zones(back=[(0, .026), (.12, .056), (.35, .118), (.60, .060), (.81, .018)], belly=[(0, -.044), (.16, -.090), (.40, -.128), (.62, -.066), (.81, -.026)])
    f.fins("sail under tail arm hip")
    f.scales(where=lambda s: s.y > -.09, long=.034, high=.034)
    f.side_line([(.24, .030), (.42, -.020), (.60, -.012), (.81, .000)], .0024, dash=.022)
    f.gloss([(.23, .130), (.35, .166), (.52, .118), (.72, .046)], .008)
    f.face(mouth=[(-.01, -.036), (.016, -.042), (.032, -.040), (.044, -.028)])
    return f


@kind
def crucian():
    """Ruutana: round as a coin and just as golden."""
    f = Fish("crucian", paints(("dda73c", "ab7a28"), ("85722f", "605224"), ("f7da83", "d2ab55"), ("c4633a", "954527"), iris=("f7d98a", "caa450")))
    f.body(top=[(0, .002), (.04, .054), (.10, .110), (.19, .176), (.31, .214), (.46, .200), (.62, .136), (.74, .080), (.82, .060)],
           low=[(0, -.030), (.05, -.076), (.14, -.134), (.26, -.182), (.38, -.192), (.52, -.164), (.66, -.106), (.76, -.066), (.82, -.056)],
           wide=.44, stem=.82, blunt=.034, gill=(.215, .045, .007), tip=-.012)
    f.dorsal("sail", .315, .665, .110, back=.62, lean=.040, trail=.040, hollow=-.22, peak=.2, front=.75, rays=13)
    f.dorsal("under", .635, .730, .092, back=.60, lean=.030, trail=.035, hollow=-.12, below=True, rays=7)
    f.tail_fin(.126, fork=.22, blunt=.14, rays=11)
    f.limb("arm", (.242, -.066), (.252, -.100), .118, 5, 56, side=.8)
    f.limb("hip", (.345, None), (.385, None), .104, 72, 20, side=.8, flap=.03)
    f.eye(.092, .030, .036, ahead=.40)
    f.zones(back=[(0, .040), (.12, .076), (.35, .122), (.60, .086), (.82, .030)], belly=[(0, -.044), (.16, -.096), (.40, -.126), (.62, -.090), (.82, -.036)])
    f.fins("sail under tail arm hip")
    f.scales(where=lambda s: s.y > -.10, long=.044, high=.046, thick=.0034)
    f.gloss([(.22, .128), (.34, .156), (.52, .130), (.74, .062)], .008)
    f.face(mouth=[(-.01, -.022), (.018, -.028), (.034, -.025), (.044, -.012)])
    return f


@kind
def goldfish():
    """Kultakala: a round golden one with a veil for a tail."""
    f = Fish("goldfish", paints(("fbb02d", "dd8420"), ("ee7f29", "c75d1c"), ("fff0b0", "efcb78"), ("ffcf5c", "e89d35"), ("blush", "a06e5c", "a06e5c", "tone", "soft"),
                                iris=("fff0b0", "e3bd62"), gloss=("b4b0a0", "9a968a", "tone")), middle=.36, beat=(.020, .24, .15, 1.4))
    f.body(top=[(0, .000), (.035, .052), (.09, .100), (.18, .156), (.28, .172), (.39, .144), (.50, .088), (.58, .054)],
           low=[(0, -.030), (.045, -.074), (.13, -.132), (.24, -.172), (.33, -.166), (.43, -.120), (.51, -.070), (.58, -.048)],
           wide=.66, stem=.58, blunt=.036, gill=(.185, .040, .007), tip=-.012)
    f.dorsal("sail", .20, .46, .150, back=.44, lean=.060, trail=.055, hollow=.02, peak=.15, front=.8, rays=11)
    f.dorsal("under", .42, .50, .120, back=.55, lean=.075, trail=.075, hollow=-.10, below=True, rays=6)
    f.tail_fin(.215, fork=.50, blunt=.10, power=1.1, rays=15, rows=5, ripple=.045, curl=(0, 0, -.05))
    # A second veil, spread out to the sides.
    top, low = float(f.top(.58)), float(f.low(.58))
    f.fan("tail2", lambda q: np.stack([0 * q, top * .5 + (low * .9 - top * .5) * q, .565 + 0 * q], -1),
          [(.150, .040, .90), (.165, -.040, .915), (.130, -.080, .84), (.120, -.130, .90), (.080, -.200, .93), (.030, -.200, .88)], rays=11, rows=4, both=True,
          flap=(.05, .02, 0), lag=.9)
    f.limb("arm", (.210, -.062), (.222, -.100), .130, 5, 60, side=.8, flap=.07)
    f.limb("hip", (.280, None), (.320, None), .120, 76, 24, side=.8, flap=.04)
    f.eye(.082, .030, .042, ahead=.42)
    f.zones(back=[(0, .062), (.10, .080), (.28, .104), (.44, .074), (.58, .020), (1, .06)], belly=[(0, -.050), (.12, -.092), (.30, -.112), (.46, -.074), (.58, -.030), (1, -.3)])
    f.fins("sail", root=0)
    f.fins("under tail tail2 arm hip", root=.10)
    f.scales(long=.040, high=.044, thick=.0028, where=lambda s: s.y > -.10, end=.57)
    f.blush(.108, -.034, .026)
    f.gloss([(.19, .120), (.28, .132), (.40, .110), (.52, .058)], .009)
    f.face(mouth=[(-.01, -.024), (.016, -.031), (.034, -.030), (.047, -.016)], thick=.0034)
    return f


@kind
def minnow():
    """Mutu: a finger long, with a red belly and a row of blots."""
    f = Fish("minnow", paints(("e3cf80", "b39e5a"), ("6f8f4a", "4d6938"), ("ea6a48", "c04b33"), ("f0b878", "c98c50"), ("blot", "45603c", "30452c"), ("blush", "a06e5c", "a06e5c", "tone", "soft"),
                              iris=("f6dc8c", "c9a552")))
    f.body(top=[(0, .012), (.04, .050), (.11, .082), (.26, .108), (.42, .108), (.60, .080), (.80, .044)],
           low=[(0, -.022), (.05, -.060), (.15, -.098), (.31, -.122), (.46, -.112), (.62, -.074), (.80, -.042)],
           wide=.70, stem=.80, blunt=.040, gill=(.215, .040, .006), tip=-.004)
    f.dorsal("sail", .46, .57, .110, back=.52, lean=.045, trail=.045, hollow=-.10, peak=.2, front=.8, rays=7)
    f.dorsal("under", .58, .68, .092, back=.52, lean=.035, trail=.04, hollow=-.08, below=True, rays=6)
    f.tail_fin(.125, fork=.34, blunt=.14, rays=11)
    f.limb("arm", (.245, -.055), (.252, -.085), .120, 0, 52, side=.8)
    f.limb("hip", (.400, None), (.430, None), .090, 70, 20, rays=5, flap=.03)
    f.eye(.098, .022, .046, ahead=.42)
    f.zones(back=[(0, .044), (.12, .060), (.35, .066), (.60, .048), (.80, .024)], belly=[(0, -.030), (.10, -.052), (.30, -.054), (.52, -.056), (.66, -.050), (.80, -.036)])
    f.fins("sail under tail arm hip")
    rng = np.random.default_rng(5)
    spots = [(z, .018 + .008 * (i % 2) - .02 * max(0, z - .5), .026 - .012 * max(0, z - .45), .030 - .022 * max(0, z - .3)) for i, z in enumerate(np.arange(.265, .80, .062))]
    f.paint("blot", lambda s: np.any([((s.z - z) / a) ** 2 + ((s.y - y) / b) ** 2 < 1 + .5 * noise(s.p, 40, i) for i, (z, y, a, b) in enumerate(spots)], axis=0))
    f.blush(.130, -.040, .026)
    f.gloss([(.22, .080), (.38, .086), (.56, .064), (.74, .034)], .008)
    f.face(mouth=[(-.01, -.022), (.018, -.029), (.038, -.028), (.054, -.012)], thick=.0040)
    return f


@kind
def chub():
    """Turpa: a stout one with thick pale lips and scales edged in black."""
    f = Fish("chub", paints(("d9d1a4", "a8a078"), ("6f7a52", "4e573a"), ("fbf3d6", "dccfa8"), ("ee8b45", "be6330"), dark=("59614a", "3f4636"), tone=("545048", "545048", "tone"),
                            iris=("f1cf6e", "bf9a42")))
    f.body(top=[(0, .020), (.045, .062), (.13, .094), (.27, .120), (.42, .124), (.60, .098), (.81, .052)],
           low=[(0, -.040), (.05, -.070), (.16, -.100), (.32, -.120), (.48, -.112), (.64, -.080), (.81, -.050)],
           wide=.72, stem=.81, blunt=.046, gill=(.225, .045, .007), tip=-.008)
    f.dorsal("sail", .42, .55, .120, back=.55, lean=.045, trail=.045, hollow=-.04)
    f.dorsal("under", .60, .71, .100, back=.55, lean=.035, trail=.04, hollow=-.10, below=True)
    f.tail_fin(.140, fork=.36, blunt=.10)
    f.limb("arm", (.262, -.060), (.270, -.092), .120, 0, 50)
    f.limb("hip", (.390, None), (.425, None), .104, 68, 20, flap=.03)
    f.eye(.112, .032, .034, ahead=.42)
    # Lips: a soft ring round the front of its snout.
    f.hose("lip", [(0, -.014, -.004), (.030, -.016, .012), (.046, -.020, .040), (.050, -.024, .058)], [.012, .012, .010, .005], "belly", sides=6, steps=6, both=True)
    f.zones(back=[(0, .034), (.12, .060), (.35, .064), (.60, .046), (.81, .018)], belly=[(0, -.040), (.16, -.076), (.40, -.080), (.62, -.052), (.81, -.034)])
    f.fins("sail", "dark")
    f.fins("tail", "dark")
    f.fins("under arm hip")
    f.scales(long=.046, high=.046, thick=.0052, where=lambda s: s.y > -.092)
    f.gloss([(.25, .092), (.40, .098), (.58, .074), (.76, .040)], .007)
    f.face(mouth=[(-.01, -.030), (.02, -.034), (.05, -.033), (.070, -.020)], thick=.0036)
    return f


@kind
def ide():
    """Sayne: a big golden cousin of the roach."""
    f = Fish("ide", paints(("ecc874", "bb9550"), ("466473", "314a58"), ("fdf0c8", "dcc592"), ("dc5a37", "aa3f27"), iris=("f5d568", "c49f3e")))
    f.body(top=[(0, .010), (.045, .050), (.12, .086), (.22, .136), (.34, .152), (.50, .134), (.66, .092), (.81, .050)],
           low=[(0, -.024), (.05, -.052), (.14, -.086), (.30, -.120), (.44, -.120), (.58, -.094), (.70, -.064), (.81, -.047)],
           wide=.58, stem=.81, blunt=.038, gill=(.21, .045, .006), tip=-.004)
    f.dorsal("sail", .40, .52, .120, back=.45, lean=.050, trail=.045, hollow=.04)
    f.dorsal("under", .59, .715, .100, back=.42, lean=.035, trail=.03, below=True)
    f.tail_fin(.142, fork=.42, blunt=.08)
    f.limb("arm", (.245, -.056), (.254, -.088), .125, 0, 50)
    f.limb("hip", (.385, None), (.418, None), .104, 68, 18, flap=.03)
    f.eye(.095, .026, .030, ahead=.40)
    f.zones(back=[(0, .030), (.12, .050), (.35, .078), (.60, .052), (.81, .018)], belly=[(0, -.038), (.16, -.072), (.40, -.084), (.62, -.056), (.81, -.032)])
    f.fins("sail", "back")
    f.fins("under tail arm hip")
    f.scales(where=lambda s: s.y > -.06, long=.029, high=.029, thick=.0022)
    f.gloss([(.24, .102), (.38, .112), (.56, .084), (.75, .040)], .007)
    f.face(mouth=[(-.01, -.020), (.020, -.025), (.040, -.022), (.052, -.010)])
    return f
