using System.Collections.Generic;
using Godot;

public partial class BulletPool : Node2D
{
	[Export] public PackedScene BulletScene { get; set; } = null!;
	[Export] public int InitialSize { get; set; } = 20;

	private readonly Queue<Bullet> _pool = new();

	public override void _Ready()
	{
		AddToGroup("bullet_pool");
		for (var i = 0; i < InitialSize; i++)
			_pool.Enqueue(CreateBullet());
	}

	public Bullet Get(Vector2 position, Vector2 direction)
	{
		var bullet = _pool.Count > 0 ? _pool.Dequeue() : CreateBullet();
		bullet.Reset(position, direction);
		return bullet;
	}

	public void Return(Bullet bullet)
	{
		if (!bullet.Visible)
			return;

		bullet.Hide();
		bullet.SetPhysicsProcess(false);
		bullet.Velocity = Vector2.Zero;
		bullet.CollisionLayer = 0;
		bullet.CollisionMask = 0;
		_pool.Enqueue(bullet);
	}

	private Bullet CreateBullet()
	{
		var bullet = BulletScene.Instantiate<Bullet>();
		bullet.ConfigurePool(this);
		bullet.Hide();
		bullet.SetPhysicsProcess(false);
		bullet.CollisionLayer = 0;
		bullet.CollisionMask = 0;
		AddChild(bullet);
		return bullet;
	}
}
