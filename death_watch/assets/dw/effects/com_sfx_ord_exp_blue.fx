ParticleEmitter("Smoke")
{
	MaxParticles(3, 3);
	StartDelay(0, 0);
	BurstDelay(0.001, 0.001);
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
			PositionX(-0.5, 0.5);
			PositionY(0, 1);
			PositionZ(-0.5, 0.5);
		}
		Offset()
		{
			PositionX(0, 0);
			PositionY(0, 0);
			PositionZ(0, 0);
		}
		PositionScale(0, 0);
		VelocityScale(0.2, 0.7);
		InheritVelocityFactor(0, 0);
		Size(0, 0.3, 0.5);
		Red(0, 255, 255);
		Green(0, 255, 255);
		Blue(0, 255, 255);
		Alpha(0, 10, 20);
		StartRotation(0, 0, 360);
		RotationVelocity(0, -40, 0);
		FadeInTime(0);
	}
	Transformer()
	{
		LifeTime(1);
		Position()
		{
			LifeTime(7);
			Accelerate(0, -0.05, 0);
		}
		Size(0)
		{
			LifeTime(2);
			Scale(4);
		}
		Color(0)
		{
			LifeTime(1);
			Move(128, 128, 128, -20);
		}
	}
	GEOMETRY()
	{
		BlendMode("NORMAL");
		Type("PARTICLE");
		Texture("com_sfx_smoke3");
	}
	ParticleEmitter("Sparks")
	{
		MaxParticles(2, 2);
		StartDelay(0, 0);
		BurstDelay(0.001, 0.001);
		BurstCount(2, 2);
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
				PositionY(0, 0);
				PositionZ(0, 0);
			}
			PositionScale(0, 0);
			VelocityScale(0, 0);
			InheritVelocityFactor(0, 0);
			Size(0, 0.3, 0.9);
			Red(0, 255, 255);
			Green(0, 184, 200);
			Blue(0, 17, 32);
			Alpha(0, 0, 0);
			StartRotation(0, 0, 360);
			RotationVelocity(0, 0, 0);
			FadeInTime(0);
		}
		Transformer()
		{
			LifeTime(0.2);
			Position()
			{
				LifeTime(0.5);
			}
			Size(0)
			{
				LifeTime(0.2);
			}
			Color(0)
			{
				LifeTime(0.01);
				Reach(255, 255, 255, 255);
				Next()
				{
					LifeTime(0.19);
					Reach(255, 128, 0, 255);
				}
			}
		}
		GEOMETRY()
		{
			BlendMode("ADDITIVE");
			Type("ANIMATED");
			TimePerFrame(0.015);
			FrameSize(64);
			TotalFrames(16);
			Looping(1);
			Texture("com_sfx_ord_exp_sparks_blue");
		}
		ParticleEmitter("ASparks")
		{
			MaxParticles(3, 3);
			StartDelay(0, 0);
			BurstDelay(0.001, 0.001);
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
					PositionX(-1, 1);
					PositionY(-1, 1);
					PositionZ(-1, 1);
				}
				Offset()
				{
					PositionX(0, 0);
					PositionY(0, 0);
					PositionZ(0, 0);
				}
				PositionScale(0.5, 0.5);
				VelocityScale(2, 7);
				InheritVelocityFactor(0, 0);
				Size(0, 0.01, 0.02);
				Red(0, 255, 255);
				Green(0, 255, 255);
				Blue(0, 255, 255);
				Alpha(0, 255, 255);
				StartRotation(0, 0, 360);
				RotationVelocity(0, -180, 180);
				FadeInTime(0);
			}
			Transformer()
			{
				LifeTime(0.2);
				Position()
				{
					LifeTime(0.2);
					Accelerate(0, -5, 0);
				}
				Size(0)
				{
					LifeTime(2);
					Scale(3);
				}
				Color(0)
				{
					LifeTime(0.2);
					Move(0, 0, 0, 0);
				}
			}
			GEOMETRY()
			{
				BlendMode("ADDITIVE");
				Type("SPARK");
				SparkLength(0.025);
				Texture("com_sfx_laser_blue");
			}
		}
	}
}
