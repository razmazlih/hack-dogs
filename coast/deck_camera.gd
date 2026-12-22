extends Node3D
## The ferry moves outside the road network. Its control frame and optical
## centre inherit the actual roll, pitch and heading of the upper deck.
const ID := "camera_ferry"
var _forward := Basis.IDENTITY
var _prepare: Callable

func mount(ferry) -> Dictionary:
    name="SternCamera"
    ferry._launch.add_child(self)
    _prepare=ferry.show_deck
    _forward=Basis.looking_at(ferry.DECK_AIM-ferry.DECK_LENS,Vector3.UP)
    transform=Transform3D(_forward,ferry.DECK_LENS)
    return {"id":ID,"kind":"camera","name":"מצלמת המעבורת","zone":"המפרץ","node":self}

func prepare_feed() -> void:
    _prepare.call()

func pan(mode: int) -> void:
    var horizontal:=0. if mode in [0,3] else (1.15 if mode==1 else -1.15)
    basis=Basis(Vector3.UP,horizontal)*_forward

func view(yaw: float=0., pitch: float=0.) -> Transform3D:
    var pivot:=Basis(Vector3.UP,yaw)*_forward*Basis(Vector3.RIGHT,pitch)
    var orientation:=global_basis.orthonormalized()*_forward.inverse()*pivot
    return Transform3D(orientation,global_position)
