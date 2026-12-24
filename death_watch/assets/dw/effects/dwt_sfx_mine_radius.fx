ParticleEmitter("Halo")
{
	MaxParticles(-1, -1);
	StartDelay(0, 0);
	BurstDelay(0.05, 0.05);
	BurstCount(1, 1);
	MaxLodDist(50);
	MinLodDist(10);
	BoundingRadius(5);
	SoundName("");
	Size(1, 1);
	Hue(255, 255);
	Saturation(255, 255);
	Value(255, 255);
	Alpha(255, 255);
	Spawner()
	{
		Spread()
		{
			PositionX(0, 0);
			PositionY(0, 0);
			PositionZ(0, 0);
		}
		Offset()
		{
			PositionX(0, 0);
			PositionY(-0.5, -0.5);
			PositionZ(0, 0);
		}
		PositionScale(0, 0);
		VelocityScale(0, 0);
		InheritVelocityFactor(0, 0);
		Size(0, 5.5, 5.5);
		Red(0, 255, 255);
		Green(0, 0, 0);
		Blue(0, 0, 0);
		Alpha(0, 0, 0);
		StartRotation(0, 0, 0);
		RotationVelocity(0, 0, 0);
		FadeInTime(0);
	}
	Transformer()
	{
		LifeTime(0.1);
		Position()
		{
			LifeTime(1);
		}
		Size(0)
		{
			LifeTime(0.1);
			Scale(1);
		}
		Color(0)
		{
			LifeTime(0.1);
			Reach(0, 0, 0, 255);
		}
	}
	GEOMETRY()
	{
		BlendMode("ADDITIVE");
		Type("PARTICLE");
		Texture("com_sfx_flashring2");
	}
	ParticleEmitter("com_sfx_weap_grenade_thermal")
	{
		MaxParticles(500, 500);
		StartDelay(0, 0);
		BurstDelay(0.2, 0.2);
		BurstCount(1, 1);
		MaxLodDist(50);
		MinLodDist(10);
		BoundingRadius(30);
		SoundName("");
		NoRegisterStep();
		Size(1, 1);
		Hue(255, 255);
		Saturation(255, 255);
		Value(255, 255);
		Alpha(255, 255);
		Spawner()
		{
			Circle()
			{
				PositionX(0, 0);
				PositionY(0, 0);
				PositionZ(0, 0);
			}
			Offset()
			{
				PositionX(0, 0);
				PositionY(0, 0);
				PositionZ(0, 0);
			}
			PositionScale(0, 0);
			VelocityScale(0, 0);
			InheritVelocityFactor(0, 0);
			Size(0, 1, 1.3);
			Red(0, 255, 255);
			Green(0, 0, 89);
			Blue(0, 0, 89);
			Alpha(0, 20, 20);
			StartRotation(0, 0, 360);
			RotationVelocity(0, 100, 500);
			FadeInTime(0);
		}
		Transformer()
		{
			LifeTime(1.5);
			Position()
			{
				LifeTime(1.5);
				Scale(0);
			}
			Size(0)
			{
				LifeTime(1.5);
				Scale(2);
			}
			Color(0)
			{
				LifeTime(0.75);
				Reach(255, 10, 10, 20);
				Next()
				{
					LifeTime(0.75);
					Reach(255, 0, 0, 20);
				}
			}
		}
		GEOMETRY()
		{
			BlendMode("ADDITIVE");
			Type("PARTICLE");
			Texture("dwt_lightflare");
		}
	}
}
