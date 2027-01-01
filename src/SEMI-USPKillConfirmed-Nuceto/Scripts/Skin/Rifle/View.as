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
    class ViewRifleSkin : BasicViewWeapon {

        private AudioDevice@ audioDevice;
        private Model@ gunModel;
		private Model@ Bottom;
		private Model@ Mid;
		private Model@ Top;
		private Model@ Supressor;
		private Model@ MagazineFull;
		private Model@ MagazineEmpty;
        private Model@ chargingHandleModel;
        private Image@[] muzzleFlashes(20);

        private AudioChunk@ fireStereoSound;
        private AudioChunk@ fireSmallReverbSound;
		private AudioChunk@ fireLargeReverbSound;
		private AudioChunk@ fireNoSpr;
		private AudioChunk@ fireNoSprFar;
        private AudioChunk@ reloadSound;
		private int shot = 10;
		private ConfigItem usp_png("usp_png", "1");
		private ConfigItem usp_spr("usp_spr", "1");

        // Constants
        // Pivots
        // Weapon
        private Vector3 pivot = Vector3(1.5, 30.0, 6.0);
        // Magazine
        private Vector3 magazinePivot = Vector3(1.5, 5.5, -0.5);
        // Charging Handle
        private Vector3 chargingHandlePivot = Vector3(9.5, -0.5, 3.5);

        // Attachment Points

        // Rear Sights
        private Vector3 rearSightAttachment = Vector3(1.5, 28.6, 0.4);
        // Front Sights
        private Vector3 frontSightAttachment = Vector3(1.5, 94.0, -0.5);
        // Charging Handle
        private Vector3 chargingHandleAttachment = Vector3(1.5, 38.5, 1.5);
        
        // Scale
        // Weapon and global scale multiplier.
        private float globalScale = 0.015;
        // Magazine
        private float magazineScale = 0.5;
        // Rear Sights
        private float rearSightScale = 0.25;
        // Front Sights
        private float frontSightScale = 0.125;
        // Charging Handle
        // Slightly less than 0.5 to avoid z-fighting with the body.
        private float chargingHandleScale = 0.499;

        // A bunch of springs.
        private ViewWeaponSpring recoilVerticalSpring = ViewWeaponSpring(200, 24);
        private ViewWeaponSpring recoilBackSpring = ViewWeaponSpring(100, 16);
        private ViewWeaponSpring recoilRotationSpring = ViewWeaponSpring(50, 8);
        private ViewWeaponSpring horizontalSwingSpring = ViewWeaponSpring(350, 30);
        private ViewWeaponSpring verticalSwingSpring = ViewWeaponSpring(100, 12);
        private ViewWeaponSpring reloadPitchSpring = ViewWeaponSpring(150, 12, 0);
        private ViewWeaponSpring reloadRollSpring = ViewWeaponSpring(150, 16, 0);
        private ViewWeaponSpring reloadOffsetSpring = ViewWeaponSpring(150, 12, 0);
		private ViewWeaponSpring ZOffsetSpring = ViewWeaponSpring(150, 12, 0);
        private ViewWeaponSpring sprintSpring = ViewWeaponSpring(100, 10, 0);
        private ViewWeaponSpring raiseSpring = ViewWeaponSpring(200, 20, 1);
        private Vector3 swingFromSpring = Vector3();

        // A bunch of events.
        private ViewWeaponEvent magazineTouched = ViewWeaponEvent();
        private ViewWeaponEvent magazineRemoved = ViewWeaponEvent();
        private ViewWeaponEvent magazineInserted = ViewWeaponEvent();
        private ViewWeaponEvent chargingHandlePulled = ViewWeaponEvent();

        // A bunch of states.
        private double lastSprintState = 0;
        private double lastRaiseState = 0;
        
        // I need trueReloadProgress because reloadProgress
        // is choppy.
        private double trueReloadProgress = 2.5;

        // The parts are drawn with a scale of 0.075 and a shift of (0, 60, 60) on top of the
        // 0.015 view scale; one matrix (GetModelMatrix) does both, so the gun, the muzzle, the
        // sight and the charm all use it. Attachment points are in model voxels.
        private float modelScale = 0.015 * 0.075;
        private Vector3 modelShift = Vector3(0.0, 60.0, 60.0);
        private Vector3 sightAttachment = Vector3(0.0, 205.0, -191.0);      // front sight tip
        private Vector3 muzzleAttachment = Vector3(0.0, 218.0, -156.0);
        private Vector3 suppressedMuzzleAttachment = Vector3(0.0, 459.0, -167.0);
        private Vector3 caseEjectAttachment = Vector3(-20.0, 60.0, -150.0); // right of the slide
        private Vector3 charmAttachment = Vector3(26.0, 120.0, -130.0);     // left side of the slide, ahead of the hand

        Matrix4 GetModelMatrix() {
            return GetViewWeaponMatrix() * CreateScaleMatrix(modelScale) * CreateTranslateMatrix(modelShift);
        }

        Vector3 GetMuzzleAttachment() {
            return usp_spr.IntValue > 0 ? suppressedMuzzleAttachment : muzzleAttachment;
        }

        // hand offsets below are written in the old 0.015 frame
        Vector3 HandToModel(Vector3 v) {
            return v * (0.015 / modelScale) - modelShift;
        }

        Matrix4 AdjustToReload(Matrix4 mat) {
            if (trueReloadProgress < 0.60) {
                reloadRollSpring.desired = 1;
				ZOffsetSpring.desired = 0.1;
            } else if (trueReloadProgress < 0.90) {
                reloadPitchSpring.desired = 0.3;
                reloadRollSpring.desired = 0;
				ZOffsetSpring.desired = 0;
            } else {
                reloadPitchSpring.desired = 0;
                reloadRollSpring.desired = 0;
				ZOffsetSpring.desired = 0;
            }

            if (magazineTouched.WasActivated()) {
                magazineTouched.Acknowledge();
                reloadPitchSpring.velocity = 2;
            }

            if (magazineRemoved.WasActivated()) {
                magazineRemoved.Acknowledge();
                reloadPitchSpring.velocity = -2;
                charmVerticalSwingSpring.velocity += 0.1F;
            }

            if (magazineInserted.WasActivated()) {
                magazineInserted.Acknowledge();
                reloadPitchSpring.velocity = 4;
                charmVerticalSwingSpring.velocity += 0.1F;
				ZOffsetSpring.desired = 0.5;
            }

            if (chargingHandlePulled.WasActivated()) {
                chargingHandlePulled.Acknowledge();
                reloadPitchSpring.velocity = 6;
                charmVerticalSwingSpring.velocity += 0.2F;
                reloadOffsetSpring.velocity = 2;
            }
            
            mat *= CreateEulerAnglesMatrix( Vector3(0.0, 0.6, 00) * reloadRollSpring.position );
            mat *= CreateEulerAnglesMatrix( Vector3(-1, 0.0, 0.0) * reloadPitchSpring.position );
            mat *= CreateTranslateMatrix( Vector3(0.0, -1, 0) * reloadOffsetSpring.position );
			mat *= CreateTranslateMatrix( Vector3(0.0, 0, -1) * ZOffsetSpring.position );

            return mat;
        }

        Vector3 GetMagazineOffset() {
		    Vector3 magazineAttachment = Vector3(2, 33, 8);
            if (trueReloadProgress < 0.20) {
                return magazineAttachment - pivot;
            } else if (trueReloadProgress < 0.25) {
                magazineRemoved.Activate();
                return Mix(
                    magazineAttachment - pivot,
                    magazineAttachment - pivot + Vector3(0.0, -100.0, 300.0),
                    SmoothStep(Min(1.0, (trueReloadProgress-0.20) / 0.05))
                );
            } else if (trueReloadProgress < 0.40) {
                return magazineAttachment - pivot + Vector3(0.0, -100.0, 300.0);
            } else if (trueReloadProgress < 0.50) {
                return Mix(
                    magazineAttachment - pivot + Vector3(0.0, -100.0, 300.0),
                    magazineAttachment - pivot,
                    SmoothStep(Min(1.0, (trueReloadProgress-0.4) / 0.1))
                );
            } else {
                magazineInserted.Activate();
                return magazineAttachment - pivot;
            }
        }

        Vector3 GetLeftHandOffset() {
		    Vector3 chargingHandleOffset = Vector3(1, 33, 6) + Vector3(0, 5, -5)-pivot;
            if (trueReloadProgress < 0.10) {
                return Mix(
                    Vector3(2, 37, 8)-pivot,
                    (GetMagazineOffset() + Vector3(0, 0, 15.0)) / 11,
                    SmoothStep(Min(1.0, (trueReloadProgress) / 0.10))
                );
            } else if (trueReloadProgress < 0.60) {
                magazineTouched.Activate();
                return (GetMagazineOffset() + Vector3(0, 0, 15.0)) / 11;
				
			}else if (trueReloadProgress < 0.70) {
                return Mix(
                    (GetMagazineOffset() + Vector3(0, 0, 15.0)) / 11,
                    chargingHandleOffset,
                    SmoothStep(Min(1.0, (trueReloadProgress-0.60) / 0.10))
                );
            } else if (trueReloadProgress < 0.80) {
                chargingHandlePulled.Activate();
                return Mix(
                    chargingHandleOffset,
                    chargingHandleOffset + Vector3(0, -15, 0),
                    SmoothStep(Min(1.0, (trueReloadProgress-0.70) / 0.10))
                );
            
            } else if (trueReloadProgress < 1) {
                return Mix(
                    chargingHandleOffset + Vector3(0, -15, 0),
                    Vector3(2, 37, 8)-pivot,
                    SmoothStep(Min(1.0, (trueReloadProgress-0.80) / 0.13))
                );
            }else {
                return Vector3(2, 37, 8)-pivot;
            }
        }

        Vector3 GetRightHandOffset() {
		    if (trueReloadProgress < 0.60) {
                return Mix(
                    Vector3(2, 37, 5)-pivot,
                    Vector3(4, 40, 2)-pivot,
                    SmoothStep(Min(1.0, (trueReloadProgress) / 0.10))
                );
            } else if (trueReloadProgress < 0.70) {
			  return Mix(
                    Vector3(4, 40, 2)-pivot,
                    Vector3(2, 37, 5)-pivot,
                    SmoothStep(Min(1.0, (trueReloadProgress-0.60) / 0.10))
                );
			} else {
			
            return Vector3(2, 37, 5)-pivot;
			
			}
        }

        ViewRifleSkin(Renderer@ r, AudioDevice@ dev){
            super(r);
            @audioDevice = dev;
            @Bottom = renderer.RegisterModel
                ("Models/Weapons/Rifle/Bottom.kv6");
			@Mid = renderer.RegisterModel
                ("Models/Weapons/Rifle/Mid.kv6");
			@Top = renderer.RegisterModel
                ("Models/Weapons/Rifle/Top.kv6");
			@Supressor = renderer.RegisterModel
                ("Models/Weapons/Rifle/Supressor.kv6");
            @MagazineFull = renderer.RegisterModel
                ("Models/Weapons/Rifle/MagazineFull.kv6");
			@MagazineEmpty = renderer.RegisterModel
                ("Models/Weapons/Rifle/MagazineEmpty.kv6");
            @chargingHandleModel = renderer.RegisterModel
                ("Models/Weapons/Rifle/ChargingHandle.kv6");

            @fireStereoSound = dev.RegisterSound
                ("Sounds/Weapons/Rifle/FireStereo.opus");
			@fireNoSpr = dev.RegisterSound
                ("Sounds/Weapons/Rifle/FireNoSpr.opus");
			@fireNoSprFar = dev.RegisterSound
                ("Sounds/Weapons/Rifle/FireNoSprFar.opus");
            @reloadSound = dev.RegisterSound
                ("Sounds/Weapons/Rifle/ReloadLocal.opus");
                
            for ( uint i = 0; i < 20; i++ ) {
                string path = "Gfx/Weapons/USPKillConfirmed/Flash/";
                path += i / 100;            // hundreds
                path += i % 100 / 10;       // tens
                path += i % 10;             // units
                path += ".png";
                @muzzleFlashes[i] = renderer.RegisterImage(path);
            }
            
            raiseSpring.position = 1;
            charmRaiseSpring.position = 1;

            // the png scope is drawn by BasicViewWeapon::Draw2D when cg_pngScope is on
            @scopeImage = renderer.RegisterImage(usp_png.IntValue < 2 ? "Gfx/Weapons/USPKillConfirmed/Scope1.png"
                : (usp_png.IntValue == 2 ? "Gfx/Weapons/USPKillConfirmed/Scope2.png" : "Gfx/Weapons/USPKillConfirmed/Scope3.png"));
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
            reloadOffsetSpring.Update(dt);
			ZOffsetSpring.Update(dt);
            trueReloadProgress += dt/2.5;
            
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

            charmSprintSpring.desired = isSprintingActive ? 1 : 0;
            charmRaiseSpring.desired = isRaised ? 0 : 1;

            swingFromSpring = Vector3(horizontalSwingSpring.position, 0, verticalSwingSpring.position);
        }

        void WeaponFired(){
            BasicViewWeapon::WeaponFired();

            if(!IsMuted){
                Vector3 origin = Vector3(0.4f, -0.3f, 0.5f);
                AudioParam param;
                param.volume = 1.f;
                param.referenceDistance = 1.f;
				if(usp_spr.IntValue > 0){
                   audioDevice.PlayLocal(fireStereoSound, origin, param);
				}else{
				   param.volume = 0.5f;
				   audioDevice.PlayLocal(fireNoSpr, origin, param);
				}
            }

            recoilVerticalSpring.velocity = recoilVerticalSpring.velocity + 1.0;
            recoilBackSpring.velocity = recoilBackSpring.velocity + 0.65;
            recoilRotationSpring.velocity = recoilRotationSpring.velocity + GetRandom()*2-1;
            charmHorizontalSwingSpring.velocity += (GetRandom() * 2 - 1) * 0.1F;
            charmVerticalSwingSpring.velocity += 0.3F;
			
			shot--;
        }

        void ReloadingWeapon() {
            magazineTouched.Reset();
            magazineRemoved.Reset();
            magazineInserted.Reset();
            chargingHandlePulled.Reset();

            if(!IsMuted){
                Vector3 origin = Vector3(0.4f, -0.3f, 0.5f);
                AudioParam param;
                param.volume = 1.f;
                audioDevice.PlayLocal(reloadSound, origin, param);
            }
            
            trueReloadProgress = 0;
            charmHorizontalSwingSpring.velocity += 0.1F;
            charmVerticalSwingSpring.velocity += 0.1F;
        }

                Matrix4 GetViewWeaponMatrix() { 
            Matrix4 mat;
            mat = CreateEulerAnglesMatrix(Vector3(0.2, -0.0, -0.8)*sprintSpring.position) * mat;
            mat = CreateTranslateMatrix(Vector3(0.0, -0.1, 0.05)*sprintSpring.position) * mat;
            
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
            mat = mat * CreateTranslateMatrix(recoilOffset);

            // Weapon offset that transitions between aiming and not aiming; aimed, the front
            // sight of the model sits on the line of sight.
            float weapSide = Clamp(cg_viewWeaponSide.FloatValue, -1.0F, 1.0F);
            bool leftHanded = weapSide < 0.0F;
            float sp = 1.0F - AimDownSightStateSmooth;
            Vector3 sightPos = (sightAttachment + modelShift) * modelScale;
            Vector3 trans = Mix(Vector3(-0.13, 0.3, 0.2), Vector3(0.0, 0.2, -sightPos.z), AimDownSightStateSmooth);

            // manual adjustment
            trans.x += cg_viewWeaponX.FloatValue * sp;
            trans.y += cg_viewWeaponY.FloatValue * sp;
            trans.z += cg_viewWeaponZ.FloatValue * sp;
            trans.x *= abs(weapSide);
            mat = CreateTranslateMatrix(trans) * mat; 

            // offset from when the player is walking
            // again, don't move the gun when the weapon is aimed
            mat = CreateTranslateMatrix(swing * Vector3(1.0, 0.5, 1.0) * unSightState) * mat;

            // twist the gun when strafing
            // don't rotate when scoped
            mat = mat * CreateEulerAnglesMatrix(Vector3(-2.0*swingFromSpring.z, 0, 2.0*swingFromSpring.x) * unSightState);
            mat = mat * CreateTranslateMatrix(Vector3(0.5*swingFromSpring.x, 0, 0.5*swingFromSpring.z));
            
            if (cg_trueAimDownSight.BoolValue and not cg_pngScope.BoolValue)
                mat = AdjustToAlignSight(mat, sightPos, AimDownSightStateSmooth);

            mat = AdjustToReload(mat);

            // mirror geometry when left-handed
            if (leftHanded)
                mat = CreateScaleMatrix(Vector3(-1.0F, 1.0F, 1.0F)) * mat;

            return mat;
        }

        // eye-space points on the model: ZeroSpades multiplies by the eye matrix itself
        Vector3 MuzzlePosition { get { return GetModelMatrix() * GetMuzzleAttachment(); } }
        Vector3 CaseEjectPosition { get { return GetModelMatrix() * caseEjectAttachment; } }

        void AddToScene() {
            if (cg_pngScope.BoolValue and AimDownSightStateSmooth > 0.99F) {
                LeftHandPosition = Vector3(0.0F, 0.0F, 0.0F);
                RightHandPosition = Vector3(0.0F, 0.0F, 0.0F);
                return;
            }
            // the model and the hands both follow GetViewWeaponMatrix()
            Matrix4 mat = GetModelMatrix();

            bool reloading = IsReloading;
            float reload = trueReloadProgress;
            Vector3 leftHand, rightHand;

            leftHand = mat * HandToModel(GetLeftHandOffset());
            rightHand = mat * HandToModel(GetRightHandOffset());

            ModelRenderParam param;
            Matrix4 weapMatrix = eyeMatrix * mat;
            param.depthHack = true;
			param.matrix = weapMatrix;
            renderer.AddModel(Bottom, param);
			renderer.AddModel(Mid, param);
			renderer.AddModel(Top, param);
			if(usp_spr.IntValue > 0){
			   renderer.AddModel(Supressor, param);
			}

            // draw charging handle
            Matrix4 chargingMat = weapMatrix;
			
			if(IsReloading && trueReloadProgress > 0.75){
			   shot = 10;
			}
			
			if(!IsReloading && shot != ammo){
			    shot = ammo;
			}
			
            if(shot > 0){
               chargingMat *= CreateTranslateMatrix(Vector3(1, 33, 6) - pivot);
			} else if(shot < 1 && !IsReloading){
			   chargingMat *= CreateTranslateMatrix(Vector3(0, -55, 0));
			} 

            if (!IsReloading) { 
                if (readyState < 1.0) {
                    if (readyState < 0.05) {
                        chargingMat *= CreateTranslateMatrix( Vector3(0, -55, 0) * readyState/0.10);
                    } else if (readyState < 0.15) {
                        chargingMat *= CreateTranslateMatrix( Vector3(0, -55, 0) );
                    } else if (readyState  < 0.20) {
                        chargingMat *= CreateTranslateMatrix( Vector3(0, 0, 0) * (0.15-readyState)/0.2);
                    }
                }
            } else {
			    if(shot > 0){
                   if (trueReloadProgress < 0.70) {
                    chargingMat = chargingMat;
                   } else if (trueReloadProgress < 0.75) {
                    chargingMat *= CreateTranslateMatrix( Vector3(0, -55, 0) * (trueReloadProgress - 0.70)/0.05);
				   } else if (trueReloadProgress < 0.80) {
                    chargingMat *= CreateTranslateMatrix( Vector3(0, -55, 0) * (1 - (trueReloadProgress - 0.75)/0.05));
                   }
				} else {
				   if (trueReloadProgress < 0.75) {
                    chargingMat *= CreateTranslateMatrix(Vector3(0, -55, 0));
                   } else if (trueReloadProgress < 0.80) {
                    chargingMat *= CreateTranslateMatrix( Vector3(0, -55, 0) * (1 - (trueReloadProgress - 0.75)/0.05));
                   }
				}	
            }
			
            chargingMat *= CreateScaleMatrix(1.f);
            param.matrix = chargingMat;
            renderer.AddModel(chargingHandleModel, param);

            // magazine/reload action
            Matrix4 magazineMat = weapMatrix;
            magazineMat *= CreateTranslateMatrix(GetMagazineOffset());
            magazineMat *= CreateScaleMatrix(2.f);
            param.matrix = magazineMat;
			if (trueReloadProgress < 0.40) {
			   renderer.AddModel(MagazineEmpty, param);
			}else{
               renderer.AddModel(MagazineFull, param);
			}

            // draw charms
            if (cg_weaponCharms.BoolValue) {
                Vector3 charmRot(0.0F, 0.0F, 0.0F);

                // add sway spring
                charmRot.x -= 50.0F * charmVerticalSwingSpring.position;	// pitch
                charmRot.y += 30.0F * charmHorizontalSwingSpring.position;	// yaw
                charmRot.z += 20.0F * charmHorizontalSwingSpring.position;	// roll

                // add sprint/raise spring
                charmRot += Vector3(-0.5F, -0.2F, -0.2F) * charmSprintSpring.position;
                charmRot += Vector3(0.7F, 0.5F, 0.1F) * charmRaiseSpring.position;

                // tilt backward/forward based on camera pitch
                Vector3 front = eyeMatrix.GetAxis(1);
                charmRot.x -= asin(front.z) * 0.85F;

                // avoid clipping into the weapon
                charmRot.y = abs(charmRot.y);

                // rainbow color
                param.customColor = HSV(time * 0.05F, 0.5F, 1.0F);

                // draw base, scaled to the stock charm size (0.1 at 0.033)
                param.matrix = weapMatrix
                    * CreateTranslateMatrix(charmAttachment)
                    * CreateScaleMatrix(0.0033F / modelScale);
                renderer.AddModel(charmBaseModel, param);

                param.matrix = param.matrix
                    * CreateTranslateMatrix(-0.75F, -1.0F, 1.25F)
                    * CreateEulerAnglesMatrix(charmRot)
                    * CreateEulerAnglesMatrix(Vector3(rad(90.0F), 0, rad(-90.0F)));
                renderer.AddModel(charmModel, param);
            }

            LeftHandPosition = leftHand;
            RightHandPosition = rightHand;

            // muzzle flash appears for at least two frames in order to hide screen tearing.
            if( readyState < 0.04 * (1/0.5) ) {
                renderer.ColorP = Vector4(1.0, 0.6, 0.4, 0.0);
                renderer.AddSprite( muzzleFlashes[GetRandom(muzzleFlashes.length)], weapMatrix * (GetMuzzleAttachment() + Vector3(0.0, 60.0, 0.0)), 0.5+0.1*GetRandom() , 2.0*PiF*GetRandom());
            }
        }
    }

    IWeaponSkin@ CreateViewRifleSkin(Renderer@ r, AudioDevice@ dev) {
        return ViewRifleSkin(r, dev);
    }
}
