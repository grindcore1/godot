using Godot;

public partial class Bullet : CharacterBody2D
{
	[Export] public float Speed { get; set; } = 420f;

	private BulletPool _pool = null!;

	public override void _Ready()
	{
		SetPhysicsProcess(false);
	}

	public void ConfigurePool(BulletPool pool)
	{
		_pool = pool;
	}

	public void Reset(Vector2 position, Vector2 direction)
	{
		GlobalPosition = position;
		Velocity = direction.Normalized() * Speed;
		CollisionLayer = 2;
		CollisionMask = 1;
		Modulate = Colors.White;
		Show();
		SetPhysicsProcess(true);
	}

	public override void _PhysicsProcess(double delta)
	{
		var collision = MoveAndCollide(Velocity * (float)delta);
		if (collision != null)
		{
			if (collision.GetCollider() is Crate crate && Velocity.LengthSquared() > 0)
				crate.ApplyCentralImpulse(Velocity.Normalized() * 200f);
			_pool.Return(this);
			return;
		}

		if (GlobalPosition.X < 0 || GlobalPosition.X > 1080 || GlobalPosition.Y < 0 || GlobalPosition.Y > 720)
			_pool.Return(this);
	}
}
