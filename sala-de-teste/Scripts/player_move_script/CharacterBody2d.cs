using Godot;
using System;

public partial class CharacterBody2d : CharacterBody2D
{
	public const float Speed = 300.0f;
	public const float JumpVelocity = -350.0f;
	const float gravity = 120f;
	private string animatiom;
	private Vector2 direcao; 
	private bool attacking;
	private Sprite2D sprite;
	private AnimationPlayer animation;
	private Timer timerattakc;

	 public bool is_dashing = false;
	 float dash_speed = 400f;
	 float dash_duration = 1.9f;
	 float dash_timer = 0.0f;
	 float dash_coldown = 0.6f;
	 float dash_coldown_timer = 0.0f;
	 bool can_dash = true;
	 float last_direction = 1;


	float afterimagetimer;
    public override void _Ready()
    {
        base._Ready();

		sprite = GetNode<Sprite2D>("Sprite2D");
		animation = GetNode<AnimationPlayer>("AnimationPlayer");
		
    }

	public override void _PhysicsProcess(double delta)
{
    Vector2 velocity = Velocity;

    // Gravidade
    if (!IsOnFloor())
    {
        velocity += GetGravity() * (float)delta;
    }

    // Movimento horizontal
	if (!is_dashing)
	{
    float direction = Input.GetAxis("ui_left", "ui_right");
	velocity.X = direction * Speed;

    if (direction != 0)
    {
        velocity.X = direction * Speed;
        last_direction = direction;
    }
    else
    {
        velocity.X = Mathf.MoveToward(velocity.X, 0, Speed);
    }
	}
    // Pulo
    if (Input.IsActionJustPressed("ui_accept") && IsOnFloor())
    {
        velocity.Y = JumpVelocity;
    }

    // Cooldown do dash
    dash_coldown_timer += (float)delta;

    if (!is_dashing && dash_coldown_timer >= dash_coldown)
    {
        can_dash = true;
    }

    // Iniciar dash
    if (Input.IsActionJustPressed("dash") && can_dash)
    {
    velocity = StartDash(velocity); 
    dash_coldown_timer = 0;
    }

    // Timer do dash
    if (is_dashing)
    {
        dash_timer += (float)delta;
		afterimagetimer += (float)delta;
		float dash_progress = dash_timer / dash_duration;
		velocity.X = last_direction * dash_speed;
		if(afterimagetimer <= 0)
		{

		 afterimagetimer = 0.04f;
		}
        if (dash_timer >= dash_duration)
        {
            is_dashing = false;
        }
    }

    Velocity = velocity;

    MoveAndSlide();
}

private Vector2 StartDash(Vector2 velocity)
{
    is_dashing = true;
    can_dash = false;
    dash_timer = 0;

    velocity.X = last_direction * dash_speed;

    return velocity;
}

private void CreateAfterimage()
{
    Sprite2D ghost = new Sprite2D();

    ghost.Texture = sprite.Texture;
    ghost.GlobalPosition = sprite.GlobalPosition;
    ghost.Scale = sprite.Scale;
    ghost.FlipH = sprite.FlipH;
    ghost.Rotation = sprite.Rotation;

    ghost.Modulate = new Color(1, 1, 1, 0.5f);

    GetTree().CurrentScene.AddChild(ghost);

    Tween tween = ghost.CreateTween();

    tween.TweenProperty(
        ghost,
        "modulate:a",
        0.0f,
        0.15f
    );

    tween.TweenCallback(
        Callable.From(ghost.QueueFree)
    );
}
}
