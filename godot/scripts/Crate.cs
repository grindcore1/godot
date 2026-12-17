using Godot;

public partial class Crate : RigidBody2D
{
	[Export] public Vector2 SpawnPos { get; set; }

	public override void _Ready()
	{
		GravityScale = 0;
		LinearDamp = 3;
		AngularDamp = 4;
		ContactMonitor = true;
		MaxContactsReported = 4;
		CollisionLayer = 1;
		CollisionMask = 3;
		BodyEntered += OnBodyEntered;
	}

	public override void _PhysicsProcess(double delta)
	{
		var position = GlobalPosition;
		if (position.X < -24 || position.X > 1104 || position.Y < -24 || position.Y > 744)
			_shouldRespawn = true;
	}

	private bool _shouldRespawn;

	public override void _IntegrateForces(PhysicsDirectBodyState2D state)
	{
		if (!_shouldRespawn)
			return;

		state.Transform = new Transform2D(state.Transform.Rotation, SpawnPos);
		state.LinearVelocity = Vector2.Zero;
		state.AngularVelocity = 0;
		_shouldRespawn = false;
	}

	private void OnBodyEntered(Node body)
	{
		if (body is Bullet && LinearVelocity.LengthSquared() > 0)
			ApplyCentralImpulse(-LinearVelocity.Normalized() * 200f);
	}
}
