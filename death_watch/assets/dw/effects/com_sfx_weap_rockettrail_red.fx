ParticleEmitter("Smoke")
{
	MaxParticles(-1, -1);
	StartDelay(0, 0);
	BurstDelay(0.01, 0.01);
	BurstCount(1, 1);
	MaxLodDist(50);
	MinLodDist(10);
	BoundingRadius(25);
	SoundName("");
	Size(1, 1);
	Red(255, 255);
	Green(0, 0);
	Blue(0, 0);
	Alpha(255, 255);
	Spawner()
	{
		Spread()
		{
			PositionX(-0.1, 0.1);
			PositionY(-0.1, 0.1);
			PositionZ(-0.1, 0.1);
		}
		Offset()
		{
			PositionX(0, 0);
			PositionY(0, 0);
			PositionZ(0, 0);
		}
		PositionScale(0, 0);
		VelocityScale(2, 2);
		InheritVelocityFactor(0, 0);
		Size(0, 0.1, 0.6);
		Red(255, 255);
		Green(0, 0);
		Blue(0, 0);
		Alpha(255, 255);
		StartRotation(0, 0, 0);
		RotationVelocity(0, 0, 0);
		FadeInTime(0);
	}
	Transformer()
	{
		LifeTime(1);
		Position()
		{
			LifeTime(1);
			Accelerate(0, -0.5, 0);
		}
		Size(0)
		{
			LifeTime(3);
			Scale(5);
		}
		Color(0)
		{
			LifeTime(0.2);
			Reach(255, 255, 255, 32);
			Next()
			{
				LifeTime(0.8);
				Reach(255, 255, 255, 0);
			}
		}
	}
	GEOMETRY()
	{
		BlendMode("NORMAL");
		Type("PARTICLE");
		Texture("FJR_sfx_redtrail");
	}
	ParticleEmitter("Spark_Emitter")
	{
		MaxParticles(-1, -1);
		StartDelay(0, 0);
		BurstDelay(0.005, 0.005);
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
			Circle()
			{
				PositionX(0, 0);
				PositionY(0, 0);
				PositionZ(0, 0);
			}
			Offset()
			{
				PositionX(-0.1, 0.1);
				PositionY(-0.1, 0.1);
				PositionZ(-0.1, 0.1);
			}
			PositionScale(0, 0);
			VelocityScale(0, 0);
			InheritVelocityFactor(0, 0);
			Size(0, 0.5, 0.6);
			Red(255, 255);
			Green(0, 0);
			Blue(0, 0);
			Alpha(255, 255);
			StartRotation(0, 0, 20);
			RotationVelocity(0, -90, 90);
			FadeInTime(0);
		}
		Transformer()
		{
			LifeTime(0.15);
			Position()
			{
				LifeTime(0.15);
				Reach(0, 0, 0);
			}
			Size(0)
			{
				LifeTime(0.15);
				Scale(0.25);
			}
			Color(0)
			{
				LifeTime(0.05);
				Reach(255, 100, 0, 120);
				Next()
				{
					LifeTime(0.1);
					Reach(200, 50, 0, 20);
				}
			}
		}
		GEOMETRY()
		{
			BlendMode("ADDITIVE");
			Type("PARTICLE");
			Texture("com_sfx_flashball3");
		}
		ParticleEmitter("Flare")
		{
			MaxParticles(-1, -1);
			StartDelay(0, 0);
			BurstDelay(0.05, 0.05);
			BurstCount(1, 1);
			MaxLodDist(50);
			MinLodDist(10);
			BoundingRadius(5);
			SoundName("");
			NoRegisterStep();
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
					PositionY(0, 0);
					PositionZ(0, 0);
				}
				PositionScale(0, 0);
				VelocityScale(0, 0);
				InheritVelocityFactor(0, 0);
				Size(0, 10, 10);
				Red(255, 255);
				Green(0, 0);
				Blue(0, 0);
				Alpha(255, 255);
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
					LifeTime(0.2);
					Scale(1);
				}
				Color(0)
				{
					LifeTime(0.1);
					Reach(255, 150, 50, 0);
				}
			}
			GEOMETRY()
			{
				BlendMode("ADDITIVE");
				Type("PARTICLE");
				Texture("com_sfx_flare1");
			}
		}
	}
}
