/*
 Copyright (c) 2013 yvt
 Modified by Paratrooper
 Modified by Nuceto

 This file is part of OpenSpades.

 OpenSpades is free software: you can redistribute it and/or modify
 it under the terms of the GNU General Public License as published by
 the Free Software Foundation, either version 3 of the License, or
 (at your option) any later version.

 OpenSpades is distributed in the hope that it will be useful,
 but WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 GNU General Public License for more details.

 You should have received a copy of the GNU General Public License
 along with OpenSpades.  If not, see <http://www.gnu.org/licenses/>.
 */

 namespace spades {
    class ViewSMGSpring {
        double position = 0; 
        double desired = 0;
        double velocity = 0;
        double frequency = 1;
        double damping = 1;
        
        ViewSMGSpring() {}

        ViewSMGSpring(double f, double d) {
            frequency = f;
            damping = d;
        }

        ViewSMGSpring(double f, double d, double des) {
            frequency = f;
            damping = d;
            desired = des;
        }

        void Update(double updateLength) {
            // Forces updates into at least 240 fps.
            for (double timeLeft = updateLength; timeLeft > 0; timeLeft -= 1.0/240.0) {
                double dt = Min(1.0/240.0, timeLeft); 
                double acceleration = (desired - position) * frequency;
                velocity = velocity + acceleration * dt;
                velocity -= velocity * damping * dt;
                position = position + velocity * dt;
            }
        }
    }

    class ViewSMGEvent {
        bool activated = false;
        bool acknowledged = false;

        void Activate() {
            if (!acknowledged) {
                activated = true;
            }
        }

        bool WasActivated() {
            if (!acknowledged) {
                return activated;
            } else {
                return false;
            }
        }

        void Acknowledge() {
            acknowledged = true;
        }

        void Reset() {
            activated = false;
            acknowledged = false;
        }
    }

    class ViewSMGSkin:
    IToolSkin, IViewToolSkin, IWeaponSkin,
    BasicViewWeapon {

        private AudioDevice@ audioDevice;
        private Model@ gunModel;
		private Model@ gunModel2;
		private Model@ Suppressor;
		private Model@ DotSight;
        private Model@ magazineModel;
        private Model@ rearSightModel;
		private Model@ frontSightModel;
		private ConfigItem vec_sp("vec_sp", "1");
		private ConfigItem vec_png("vec_png", "1");
		private ConfigItem vec_DotSight("vec_dotsight", "0");
		private ConfigItem vec_disablephys("vec_disablephys", "0");

        private AudioChunk@[] fireSounds(4);
		private AudioChunk@[] spfireSounds(4);
        private AudioChunk@ fireFarSound;
        private AudioChunk@ fireStereoSound;
        private AudioChunk@ reloadSound;

        // Constants
        // Pivots
        // Weapon
        private Vector3 pivot = Vector3(3.5, 35.0, 9.0);
		// Front Sight
        private Vector3 frontSightAttachment = Vector3(1.5, 94.0, -0.5);

        // Scale
        // Weapon and global scale multiplier.
        private float globalScale = 0.015;
       
        // A bunch of springs.
        private ViewSMGSpring recoilVerticalSpring = ViewSMGSpring(300, 24);
        private ViewSMGSpring recoilBackSpring = ViewSMGSpring(200, 16);
        private ViewSMGSpring recoilRotationSpring = ViewSMGSpring(100, 8);
        private ViewSMGSpring horizontalSwingSpring = ViewSMGSpring(100, 12);
        private ViewSMGSpring verticalSwingSpring = ViewSMGSpring(100, 12);
        private ViewSMGSpring reloadPitchSpring = ViewSMGSpring(150, 12, 0);
        private ViewSMGSpring reloadRollSpring = ViewSMGSpring(150, 16, 0);
		private ViewSMGSpring ZPitchSpring = ViewSMGSpring(150, 16, 0);
        private ViewSMGSpring reloadOffsetSpring = ViewSMGSpring(150, 12, 0);
        private ViewSMGSpring sprintSpring = ViewSMGSpring(100, 11, 0);
        private ViewSMGSpring raiseSpring = ViewSMGSpring(200, 20, 1);
        private Vector3 swingFromSpring = Vector3();

        // A bunch of events.
        private ViewSMGEvent magazineTouched = ViewSMGEvent();
        private ViewSMGEvent magazineRemoved = ViewSMGEvent();
        private ViewSMGEvent magazineInserted = ViewSMGEvent();
        private ViewSMGEvent chargingHandlePulled = ViewSMGEvent();

        // A bunch of states.
        private double lastSprintState = 0;
        private double lastRaiseState = 0;

        // Creates a rotation matrix from euler angles (in the form of a Vector3) x-y-z
        Matrix4 CreateEulerAnglesMatrix( Vector3 angles ) {
            Matrix4 mat = CreateRotateMatrix( Vector3(1.0, 0.0, 0.0), angles.x );
            mat = CreateRotateMatrix( Vector3(0.0, 1.0, 0.0), angles.y ) * mat;
            mat = CreateRotateMatrix( Vector3(0.0, 0.0, 1.0), angles.z ) * mat;
            
            return mat;
        }

        Matrix4 AdjustToReload(Matrix4 mat) {
            if (reloadProgress < 0.60) {
                reloadPitchSpring.desired = 0.4;
                reloadRollSpring.desired = 0.6;
            } else if (reloadProgress < 0.90) {
                reloadPitchSpring.desired = 0.2;
                reloadRollSpring.desired = -0.3;
            } else {
                reloadPitchSpring.desired = 0;
                reloadRollSpring.desired = 0;
            }

            if (magazineTouched.WasActivated()) {
                magazineTouched.Acknowledge();
                reloadPitchSpring.velocity = 4;
            }

            if (magazineRemoved.WasActivated()) {
                magazineRemoved.Acknowledge();
                reloadPitchSpring.velocity = -2;
            }

            if (magazineInserted.WasActivated()) {
                magazineInserted.Acknowledge();
                reloadPitchSpring.velocity = 4;
            }

            if (chargingHandlePulled.WasActivated()) {
                chargingHandlePulled.Acknowledge();
                reloadPitchSpring.velocity = 1;
				ZPitchSpring.velocity = 1.5;
                reloadOffsetSpring.velocity = 0.5;
            }
            
            mat *= CreateEulerAnglesMatrix( Vector3(0.0, 0.6, 0.0) * reloadRollSpring.position );
            mat *= CreateEulerAnglesMatrix( Vector3(-1.0, 0.0, 0.0) * reloadPitchSpring.position );
			mat *= CreateEulerAnglesMatrix( Vector3(0.0, 0.0, -1.0) * ZPitchSpring.position );
            mat *= CreateTranslateMatrix( Vector3(0.0, -1, 0) * reloadOffsetSpring.position );

            return mat;
        }

        Vector3 GetMagazineOffset() {
		    Vector3 magazineAttachment = Vector3(2.0, 75.0, 85.0);
            if (reloadProgress < 0.20) {
                return magazineAttachment - pivot;
            } else if (reloadProgress < 0.25) {
                magazineRemoved.Activate();
                return Mix(
                    magazineAttachment - pivot,
                    magazineAttachment - pivot + Vector3(0.0, -50, 70),
                    SmoothStep(Min(1.0, (reloadProgress-0.20) / 0.05))
                );
            } else if (reloadProgress < 0.40) {
                return magazineAttachment - pivot + Vector3(0.0, -50, 70);
            } else if (reloadProgress < 0.50) {
                return Mix(
                    magazineAttachment - pivot + Vector3(0.0, -50, 70),
                    magazineAttachment - pivot,
                    SmoothStep(Min(1.0, (reloadProgress-0.4) / 0.1))
                );
            } else {
                magazineInserted.Activate();
                return magazineAttachment - pivot;
            }
        }

        Vector3 GetLeftHandOffset() {
            Vector3 leftHandDefaultOffset = Vector3(6.0, 55.0, 12.0);
			Vector3 ChargingHandle = Vector3(12.0, 53, 4.0);
			Vector3 ChargingHandleBack = Vector3(12.0, 46, 4.0);
			Vector3 magazine = Vector3(1, -10, -20);
        
            if (reloadProgress < 0.10) {
                return Mix(
                    leftHandDefaultOffset-pivot,
                    (GetMagazineOffset()/2) + magazine,
                    SmoothStep(Min(1.0, (reloadProgress) / 0.10))
                );
            } else if (reloadProgress < 0.60) {
                magazineTouched.Activate();
                return (GetMagazineOffset()/2) + magazine;
            } else if (reloadProgress < 0.8) {
                return Mix(
                    (GetMagazineOffset()/2) + magazine,
                    ChargingHandle-pivot,
                    SmoothStep(Min(1.0, (reloadProgress-0.60) / 0.10))
                );
            }else if (reloadProgress < 0.82) {
				chargingHandlePulled.Activate();
                return Mix(
                    ChargingHandle-pivot,
                    ChargingHandleBack-pivot,
                    SmoothStep(Min(1.0, (reloadProgress-0.80) / 0.04))
                );
            }else if (reloadProgress < 0.90) {
                return Mix(
                    ChargingHandleBack-pivot,
                    leftHandDefaultOffset-pivot,
                    SmoothStep(Min(1.0, (reloadProgress-0.82) / 0.10))
                );
            } else {
                return leftHandDefaultOffset-pivot;
            }
        }

        Vector3 GetRightHandOffset() {
			return Vector3(1, 30.0, 12.0)-pivot;   
        }

        ViewSMGSkin(Renderer@ r, AudioDevice@ dev){
            super(r);
            @audioDevice = dev;
            @gunModel = renderer.RegisterModel
                ("Models/Weapons/SMG/1.kv6");
			@gunModel2 = renderer.RegisterModel
                ("Models/Weapons/SMG/2.kv6");
			@Suppressor = renderer.RegisterModel
                ("Models/Weapons/SMG/Suppressor.kv6");
			@DotSight = renderer.RegisterModel
                ("Models/Weapons/SMG/DotSight.kv6");
            @magazineModel = renderer.RegisterModel
                ("Models/Weapons/SMG/Magazine.kv6");
            @rearSightModel = renderer.RegisterModel
                ("Models/Weapons/SMG/RearSight.kv6");
			@frontSightModel = renderer.RegisterModel
                ("Models/Weapons/SMG/FrontSight.kv6");

            @fireSounds[0] = dev.RegisterSound
                ("Sounds/Weapons/SMG/V2Local1.opus");
            @fireSounds[1] = dev.RegisterSound
                ("Sounds/Weapons/SMG/V2Local2.opus");
            @fireSounds[2] = dev.RegisterSound
                ("Sounds/Weapons/SMG/V2Local3.opus");
            @fireSounds[3] = dev.RegisterSound
                ("Sounds/Weapons/SMG/V2Local4.opus");
				
			@spfireSounds[0] = dev.RegisterSound
				("Sounds/Weapons/SMG/spFire1.opus");
			@spfireSounds[1] = dev.RegisterSound
				("Sounds/Weapons/SMG/spFire2.opus");
			@spfireSounds[2] = dev.RegisterSound
				("Sounds/Weapons/SMG/spFire3.opus");
			@spfireSounds[3] = dev.RegisterSound
				("Sounds/Weapons/SMG/spFire4.opus");
				
            @fireFarSound = dev.RegisterSound
                ("Sounds/Weapons/SMG/FireFar.opus");
            @fireStereoSound = dev.RegisterSound
                ("Sounds/Weapons/SMG/FireStereo.opus");
            @reloadSound = dev.RegisterSound
                ("Sounds/Weapons/SMG/ReloadLocal.opus");

            raiseSpring.position = 1;
        }

        void Update(float dt) {
            BasicViewWeapon::Update(dt);

            recoilVerticalSpring.damping = Mix(16, 24, AimDownSightState);
            recoilBackSpring.damping = Mix(12, 20, AimDownSightState);
            recoilRotationSpring.damping = Mix(8, 16, AimDownSightState);

            recoilVerticalSpring.Update(dt);
            recoilBackSpring.Update(dt);
            recoilRotationSpring.Update(dt);

            horizontalSwingSpring.velocity = horizontalSwingSpring.velocity + swing.x * 60 * dt * 2;
            horizontalSwingSpring.Update(dt);
            verticalSwingSpring.velocity = verticalSwingSpring.velocity + swing.z * 60 * dt * 2;
            verticalSwingSpring.Update(dt);

            reloadPitchSpring.Update(dt);
            reloadRollSpring.Update(dt);
			ZPitchSpring.Update(dt);
            reloadOffsetSpring.Update(dt);
            
            sprintSpring.Update(dt);
            raiseSpring.Update(dt);

            bool isSprintingActive;
            if (sprintState >= 1) {
                isSprintingActive = true;
            } else if (sprintState > lastSprintState) {
                isSprintingActive = true;
            } else if (sprintState < lastSprintState) {
                isSprintingActive = false;
            } else if (sprintState <= 0) {
                isSprintingActive = false;
            } else {
                isSprintingActive = false;
            }

            lastSprintState = sprintState;

            if (isSprintingActive) {
                sprintSpring.desired = 1;
            } else {
                sprintSpring.desired = 0;
            }

            bool isRaised;
            if (raiseState >= 1) {
                isRaised = true;
            } else if (raiseState > lastRaiseState) {
                isRaised = true;
            } else if (raiseState < lastRaiseState) {
                isRaised = false;
            } else if (raiseState <= 0) {
                isRaised = false;
            } else {
                isRaised = false;
            }

            lastRaiseState = raiseState;

            if (isRaised) {
                raiseSpring.desired = 0.0;
            } else {
                raiseSpring.desired = 1.0;
            }
			
			if(vec_disablephys.IntValue == 0){
				swingFromSpring = Vector3(horizontalSwingSpring.position, 0, verticalSwingSpring.position);
			}
        }

        void WeaponFired(){
            BasicViewWeapon::WeaponFired();

            if(!IsMuted){
                Vector3 origin = Vector3(0.4f, -0.3f, 0.5f);
                AudioParam param;
                param.volume = 8.f;
                if (vec_sp.IntValue > 0){
				audioDevice.PlayLocal(spfireSounds[GetRandom(fireSounds.length)], origin, param);
				
				}else{
				
				audioDevice.PlayLocal(fireSounds[GetRandom(fireSounds.length)], origin, param);
				} 
            }

            recoilVerticalSpring.velocity = recoilVerticalSpring.velocity + 0.75;
            recoilBackSpring.velocity = recoilBackSpring.velocity + 0.75;
            recoilRotationSpring.velocity = recoilRotationSpring.velocity + GetRandom()*2-1;
        }

        void ReloadingWeapon() {
            magazineTouched.Reset();
            magazineRemoved.Reset();
            magazineInserted.Reset();
            chargingHandlePulled.Reset();

            if(!IsMuted){
                Vector3 origin = Vector3(0.4f, -0.3f, 0.5f);
                AudioParam param;
                param.volume = 0.5f;
                audioDevice.PlayLocal(reloadSound, origin, param);
            }
        }

        float GetZPos() {
            return 0.f - AimDownSightStateSmooth * 0.0220f;
        }

        // rotates gun matrix to ensure the sight is in
        // the center of screen (0, ?, 0).
        Matrix4 AdjustToAlignSight(Matrix4 mat, Vector3 sightPos, float fade) {
            Vector3 p = mat * sightPos;
            mat = CreateRotateMatrix(Vector3(0.f, 0.f, 1.f), atan(p.x / p.y) * fade) * mat;
            mat = CreateRotateMatrix(Vector3(-1.f, 0.f, 0.f), atan(p.z / p.y) * fade) * mat;
            return mat;
        }

        // redefined from BasicViewWeapon.as
        Matrix4 GetViewWeaponMatrix() { 
            Matrix4 mat;
			if(vec_disablephys.IntValue < 1){
				mat = CreateEulerAnglesMatrix(Vector3(0.2, -0.0, -0.8)*sprintSpring.position) * mat;
				mat = CreateTranslateMatrix(Vector3(0.0, -0.1, 0.05)*sprintSpring.position) * mat;
			}else{
				if(sprintStateSmooth > 0.f) {
					mat = CreateRotateMatrix(Vector3(0.f, 1.f, 0.f),
						sprintStateSmooth * -0.1f) * mat;
					mat = CreateRotateMatrix(Vector3(1.f, 0.f, 0.f),
						sprintStateSmooth * 0.3f) * mat;
					mat = CreateRotateMatrix(Vector3(0.f, 0.f, 1.f),
						sprintStateSmooth * -0.65f) * mat;
					mat = CreateTranslateMatrix(Vector3(0.03f, -0.15f, 0.05f)
						* sprintStateSmooth)  * mat;
				}
			}
            
            // raise gun animation
            mat = CreateRotateMatrix(Vector3(0.0, 0.0, 1.0), raiseSpring.position * -1.3) * mat;
            mat = CreateRotateMatrix(Vector3(0.0, 1.0, 0.0), raiseSpring.position * -1.2) * mat;
            mat = CreateRotateMatrix(Vector3(1.0, 0.0, 0.0), raiseSpring.position * -1) * mat;
            mat = CreateTranslateMatrix(Vector3(0.1, -0.3, 0.8) * raiseSpring.position) * mat;

            float unSightState = SmoothStep(1.0-AimDownSightState);
            
            // recoil animation
            Vector3 recoilRot;
            Vector3 recoilOffset;
            recoilRot = Vector3(-2.5 * recoilVerticalSpring.position, 0.3 * recoilRotationSpring.position, 0.3 * recoilRotationSpring.position) * unSightState;
            recoilOffset = Vector3(0.0, 0.0, -0.1) * recoilVerticalSpring.position;
            recoilOffset = recoilOffset + Vector3(0.0, -1.2, 0) * recoilBackSpring.position;

            // No recoil when the player is aiming. Multiply by (1 - aimScopingState)
            mat = CreateEulerAnglesMatrix(recoilRot) * mat;
			if(AimDownSightState == 0){
				mat = mat * CreateTranslateMatrix(recoilOffset);
			}

            // Weapon offset that transitions between aiming and not aiming.
			if(vec_DotSight.IntValue > 0){
				mat = CreateTranslateMatrix(Mix(Vector3(-0.13, 0.3,0.2),
                                            Vector3(0.009, 0.3 - recoilBackSpring.position, -(-2.45 -pivot.z)*globalScale),
                                            AimDownSightStateSmooth)) * mat;
            }else{
				mat = CreateTranslateMatrix(Mix(Vector3(-0.13, 0.3,0.2),
                                            Vector3(0.01075, 0.3 - recoilBackSpring.position, -(-1.7 -pivot.z)*globalScale),
                                            AimDownSightStateSmooth)) * mat;
			
			}
			
            // offset from when the player is walking
            // again, don't move the gun when the weapon is aimed
            mat = CreateTranslateMatrix(swing * Vector3(1.0, 0.5, 1.0) * unSightState) * mat;

            // twist the gun when strafing
            // don't rotate when scoped
			if(AimDownSightState == 0){
				mat = mat * CreateEulerAnglesMatrix(Vector3(-1.0*swingFromSpring.z, 0, 1.0*swingFromSpring.x) * unSightState);
				mat = mat * CreateTranslateMatrix(Vector3(0.5*swingFromSpring.x, 0, 0.5*swingFromSpring.z));
			}
            
            mat = AdjustToAlignSight(
                mat, 
                (frontSightAttachment-pivot + Vector3(1.263, 1, -0.8)) * globalScale, AimDownSightStateSmooth
            );

            mat = AdjustToReload(mat);

            // mirror geometry when left-handed
            if (cg_viewWeaponSide.FloatValue < 0.0F)
            	mat = CreateScaleMatrix(Vector3(-1.0F, 1.0F, 1.0F)) * mat;

            return mat;
        }

        void Draw2D() {
			if(AimDownSightState > 0.6){
				string str = "Gfx/default.png";
				if(vec_DotSight.IntValue < 1){
					switch(vec_png.IntValue){
						case 0: str = "Gfx/default.png"; break;
						case 1: str = "Gfx/scope1.png"; break;
						case 2: str = "Gfx/scope2.png"; break;
						case 3: str = "Gfx/scope3.png"; break;
						default: str = "Gfx/scope1.png"; break;	
					}
				}else{
					str = "Gfx/dotsight.png";
				}
				Image@ img = renderer.RegisterImage(str);
				float height = renderer.ScreenHeight;
				float width = height * (800.f / 600.f); 
				renderer.Color = (Vector4(1.f, 1.f, 1.f, 1.f));
				renderer.DrawImage(img,
				AABB2((renderer.ScreenWidth - width) * 0.5f,
				(renderer.ScreenHeight - height) * 0.5f,
				width, height));
				return;
			}else{
				BasicViewWeapon::Draw2D();
			}	
		}

        void AddToScene() {
		
			if(AimDownSightStateSmooth > 0.8 && vec_DotSight.IntValue < 1){
				if(vec_png.IntValue > 0){
					LeftHandPosition = Vector3(1.f, 6.f, 10.f);
					RightHandPosition = Vector3(0.f, -8.f, 20.f);
					return;
				}
			}
            Matrix4 mat = CreateScaleMatrix(globalScale);
            mat = GetViewWeaponMatrix() * mat;

            bool reloading = IsReloading;
            Vector3 leftHand, rightHand;

            leftHand = mat * GetLeftHandOffset();
            rightHand = mat * GetRightHandOffset();

            ModelRenderParam param;
			Matrix4 weapMatrix = eyeMatrix * mat;
			weapMatrix *= CreateTranslateMatrix(0.f, 0.f, -2.f);
			weapMatrix *= CreateScaleMatrix(0.23f);
			param.matrix = weapMatrix;
			param.depthHack = true;
			renderer.AddModel(gunModel, param);
			renderer.AddModel(gunModel2, param);

            // draw suppressor
            Matrix4 supMat = weapMatrix;
            supMat *= CreateTranslateMatrix(-2.5f, 164.f, 2.5f);
            supMat *= CreateScaleMatrix(0.4f);
            param.matrix = supMat;
			if(vec_sp.IntValue == 1){
				renderer.AddModel(Suppressor, param);
			}
			
			// draw dotsight
            Matrix4 dotsightMat = weapMatrix;
			dotsightMat *= CreateTranslateMatrix(-3.f, 0.f, -26.f);
            dotsightMat *= CreateScaleMatrix(0.4f, 0.3f, 0.3f);
            param.matrix = dotsightMat;
			if(vec_DotSight.IntValue > 0){
				renderer.AddModel(DotSight, param);
			}
			
			// draw sights
            Matrix4 sightMat = weapMatrix;
            sightMat *= CreateTranslateMatrix(-3.f, -10.f, -23.f);
            sightMat *= CreateScaleMatrix(0.3f);
            param.matrix = sightMat;
			if(vec_DotSight.IntValue < 1){
				renderer.AddModel(rearSightModel, param);
			}
			
			sightMat *= CreateTranslateMatrix(1.f, 350.f, 0.f);
            sightMat *= CreateScaleMatrix(1.f);
            param.matrix = sightMat;
			if(vec_DotSight.IntValue > 0){
				if(AimDownSightState < 0.7){
					renderer.AddModel(frontSightModel, param);
				}
			}else{
				renderer.AddModel(frontSightModel, param);
			}

            // magazine/reload action
            Matrix4 magazineMat = weapMatrix;
            magazineMat *= CreateTranslateMatrix(GetMagazineOffset());
            magazineMat *= CreateScaleMatrix(1.0f);
            param.matrix = magazineMat;
            renderer.AddModel(magazineModel, param);

            LeftHandPosition = leftHand;
            RightHandPosition = rightHand;                
        }
    }

    IWeaponSkin@ CreateViewSMGSkin(Renderer@ r, AudioDevice@ dev) {
        return ViewSMGSkin(r, dev);
    }
}
