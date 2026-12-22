extends RefCounted
## The 3D buffer scales independently of the full-resolution Hebrew UI.
const PERFORMANCE := Vector2i(1920,1200)
const CINEMATIC := Vector2i(2560,1600)
const PRECISION := 1000000.0
var _min := .5
var _max := 1.
var _quality := false
var _native := false
var _viewport: Window

func configure(view: Window, quality: bool, native: bool = false) -> void:
    _quality = quality
    _native = native
    _viewport = view
    var rd := RenderingServer.get_rendering_device()
    if not rd or RenderingServer.get_current_rendering_method()!="forward_plus":
        return
    # A 1:1 render needs no spatial or temporal upscaler. Use the renderer's
    # ordinary temporal anti-aliasing and disable the old scaler first.
    if _native:
        view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
        view.scaling_3d_scale = 1.
        view.use_taa = true
        return
    view.use_taa = false
    var native_temporal := false
    if RenderingServer.get_current_rendering_driver_name()=="metal":
        var lower := rd.limit_get(RenderingDevice.LIMIT_METALFX_TEMPORAL_SCALER_MIN_SCALE)
        var upper := rd.limit_get(RenderingDevice.LIMIT_METALFX_TEMPORAL_SCALER_MAX_SCALE)
        native_temporal = use_limits(lower,upper)
    view.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL if native_temporal else Viewport.SCALING_3D_MODE_FSR2
    _resize()
    if not view.size_changed.is_connected(_resize):
        view.size_changed.connect(_resize)

func use_limits(lower_millionths: int, upper_millionths: int) -> bool:
    # RenderingDevice.limit_get reports these two limits in millionths.
    if lower_millionths<=0 or upper_millionths<lower_millionths or lower_millionths>PRECISION:
        _min = .5
        _max = 1.
        return false
    _min = lower_millionths/PRECISION
    _max = minf(1.,upper_millionths/PRECISION)
    return true

func scale_for(size: Vector2i, quality: bool, native: bool = false) -> float:
    if native: return 1.
    var limit := CINEMATIC if quality else PERFORMANCE
    var desired := minf(float(limit.x)/maxi(1,size.x),float(limit.y)/maxi(1,size.y))
    return clampf(desired,_min,_max)

func _resize() -> void:
    var target := scale_for(_viewport.size,_quality,_native)
    if not is_equal_approx(_viewport.scaling_3d_scale,target):
        _viewport.scaling_3d_scale = target
