---@diagnostic disable: cast-local-type, param-type-mismatch
--
-- Dashboard Extension for FS25
--
-- Jason06 / Glowins Modschmiede
--
DashboardLive = {}

if DashboardLive.MOD_NAME == nil then
	DashboardLive.MOD_NAME = g_currentModName
	DashboardLive.MOD_PATH = g_currentModDirectory
	DashboardLive.INT_PATH = "notLoaded"
	DashboardLive.MODSETTINGSDIR = g_currentModSettingsDirectory
	createFolder(DashboardLive.MODSETTINGSDIR)
end

source(DashboardLive.MOD_PATH.."tools/gmsDebug.lua")
GMSDebug:init(DashboardLive.MOD_NAME, true, 1)
GMSDebug:enableConsoleCommands("dblDebug")

source(DashboardLive.MOD_PATH.."events/SyncClient2Server.lua")
--source(DashboardLive.MOD_PATH.."events/SyncServer2Client.lua")
source(DashboardLive.MOD_PATH.."utils/DashboardUtils.lua")
source(DashboardLive.MOD_PATH.."tools/fix_AIAutomaticSteering.lua")

DashboardLive.DELAYTIME= 3000 -- 3 seconds
DashboardLive.SCALE = 0.1

DashboardLive.SYNCDELAY = 1000

-- Crosshair color

DashboardLive.crosshairColor = string.getVector("0.5 0.5 0.5 0.5", 4)

local crosshairFile = XMLFile.loadIfExists("CROSSHAIR", DashboardLive.MODSETTINGSDIR .. "crosshair.xml")
if crosshairFile ~= nil then
	DashboardLive.crosshairColor = crosshairFile:getVector("crosshair.color(0)", DashboardLive.crosshairColor, 4)
	crosshairFile:delete()
else
	local crosshairFile = XMLFile.create("CROSSHAIR", DashboardLive.MODSETTINGSDIR .. "crosshair.xml", "crosshair")
	crosshairFile:setVector("crosshair.color(0)", DashboardLive.crosshairColor)
	crosshairFile:save(true, false)
	crosshairFile:delete()
end

DashboardLive.minimapConfig = {}
DashboardLive.vis_partly = false

-- Console

function DashboardLive:editParameter(scale)
	local scale = tonumber(scale) or DashboardLive.SCALE
	print("DBL Parameter: Scale = "..tostring(scale))
	DashboardLive.SCALE = scale
end
addConsoleCommand("dblParameter", "DBL: Change scale parameter", "editParameter", DashboardLive)

-- Standards / Basics

function DashboardLive.prerequisitesPresent(specializations)
  return SpecializationUtil.hasSpecialization(Dashboard, specializations) and SpecializationUtil.hasSpecialization(Motorized, specializations)
end

function DashboardLive.initSpecialization()
    local schema = Vehicle.xmlSchema
    schema:register(XMLValueType.STRING, Dashboard.GROUP_XML_KEY .. "#dbl", "DashboardLive command")
    schema:register(XMLValueType.STRING, Dashboard.GROUP_XML_KEY .. "#op", "DashboardLive operator")
	schema:register(XMLValueType.STRING, Dashboard.GROUP_XML_KEY .. "#page", "DashboardLive page")
	schema:register(XMLValueType.INT, Dashboard.GROUP_XML_KEY .. "#group", "DashboardLive pages group")
	schema:register(XMLValueType.BOOL, Dashboard.GROUP_XML_KEY .. "#dblActiveWithoutImplement", "return 'true' without implement")
	schema:register(XMLValueType.VECTOR_N, Dashboard.GROUP_XML_KEY .. "#dblAttacherJointIndices")
	schema:register(XMLValueType.STRING, Dashboard.GROUP_XML_KEY .. "#dblJointSide", "joint filter: front or back")
	schema:register(XMLValueType.STRING, Dashboard.GROUP_XML_KEY .. "#dblJointType", "joint filter: jointType")
	schema:register(XMLValueType.VECTOR_N, Dashboard.GROUP_XML_KEY .. "#dblSelection")
	schema:register(XMLValueType.VECTOR_N, Dashboard.GROUP_XML_KEY .. "#dblSelectionGroup")
	schema:register(XMLValueType.STRING, Dashboard.GROUP_XML_KEY .. "#dblRidgeMarker", "Ridgemarker state")
	schema:register(XMLValueType.STRING, Dashboard.GROUP_XML_KEY .. "#dblOption", "DBL Option")
	schema:register(XMLValueType.STRING, Dashboard.GROUP_XML_KEY .. "#dblTrailer", "DBL Trailer")
	dbgprint("initSpecialization : DashboardLive group options registered", 2)
	
	Dashboard.registerDashboardXMLPaths(schema, "vehicle.dashboard.dashboardLive", "dbl.base dbl.fillLevel dbl.fillType dbl.vca dbl.hlm dbl.gps dbl.gps_lane dbl.gps_width dbl.proseed dbl.selector dbl.rhm")
	DashboardLive.DBL_XML_KEY = "vehicle.dashboard.dashboardLive.dashboard(?)"
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#cmd", "DashboardLive command")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#joints")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#jointSide", "joint filter: front or back")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#jointType", "joint filter: jointType")
	schema:register(XMLValueType.VECTOR_N, DashboardLive.DBL_XML_KEY .. "#selection")
	schema:register(XMLValueType.VECTOR_N, DashboardLive.DBL_XML_KEY .. "#selectionGroup")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#state", "state")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#stateText", "OBSOLETE: stateText")
	schema:register(XMLValueType.INT, DashboardLive.DBL_XML_KEY .. "#trailer", "trailer number")
	schema:register(XMLValueType.INT, DashboardLive.DBL_XML_KEY .. "#partition", "trailer partition")
	schema:register(XMLValueType.INT, DashboardLive.DBL_XML_KEY .. "#page", "choosen page")
	schema:register(XMLValueType.INT, DashboardLive.DBL_XML_KEY .. "#group", "choosen page group")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#option", "Option")
	schema:register(XMLValueType.FLOAT, DashboardLive.DBL_XML_KEY .. "#scale", "Minimap minimum scale factor")
	schema:register(XMLValueType.FLOAT, DashboardLive.DBL_XML_KEY .. "#factor", "Factor")
	schema:register(XMLValueType.INT, DashboardLive.DBL_XML_KEY .. "#min", "Minimum")
	schema:register(XMLValueType.INT, DashboardLive.DBL_XML_KEY .. "#max", "Maximum")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#cond", "condition command")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#condValue", "condition value")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#default", "condition value")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#baseColorDarkMode", "Base color for dark mode")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#emitColorDarkMode", "Emit color for dark mode")
	schema:register(XMLValueType.FLOAT, DashboardLive.DBL_XML_KEY .. "#intensityDarkMode", "Intensity for dark mode")
	
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#audioFile", "Path to audio file")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#audioName", "Unique name of sound sample")
	schema:register(XMLValueType.INT, DashboardLive.DBL_XML_KEY .. "#loop", "repeat sound n times")
	schema:register(XMLValueType.FLOAT, DashboardLive.DBL_XML_KEY .. "#volume", "sound volume")
	schema:register(XMLValueType.BOOL, DashboardLive.DBL_XML_KEY .. "#outside", "hearable from outside?")
	schema:register(XMLValueType.FLOAT, DashboardLive.DBL_XML_KEY .. "#distance", "hearable distance")
	
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#toStack", "save value to stack")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#calculate", "add stack value")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#fromStack", "subtract stack value")
	schema:register(XMLValueType.STRING, DashboardLive.DBL_XML_KEY .. "#toLog", "debug entry: print result to log, too")
	dbgprint("initSpecialization : DashboardLive element options registered", 2)
	
	local COMPOUND_GROUP_XML_KEY = "dashboardCompounds.group(?)"
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#name", "Dashboard group name")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dbl", "DashboardLive command")
    Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#op", "DashboardLive operator")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#page", "DashboardLive page")
	Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_GROUP_XML_KEY .. "#group", "DashboardLive pages group")
	Dashboard.compoundsXMLSchema:register(XMLValueType.BOOL, COMPOUND_GROUP_XML_KEY .. "#dblActiveWithoutImplement", "return 'true' without implement")
	Dashboard.compoundsXMLSchema:register(XMLValueType.VECTOR_N, COMPOUND_GROUP_XML_KEY .. "#dblAttacherJointIndices")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblJointSide", "joint filter: front or back")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblJointType", "joint filter: jointType")
	Dashboard.compoundsXMLSchema:register(XMLValueType.VECTOR_N, COMPOUND_GROUP_XML_KEY .. "#dblSelection")
	Dashboard.compoundsXMLSchema:register(XMLValueType.VECTOR_N, COMPOUND_GROUP_XML_KEY .. "#dblSelectionGroup")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblRidgeMarker", "Ridgemarker state")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblOption", "DBL Option")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblTrailer", "DBL Trailer")
	dbgprint("initSpecialization : DashboardLive global compound group options registered", 2)
	
	local COMPOUND_GROUP_XML_KEY = "dashboardCompounds.dashboardCompound(?).group(?)"
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#name", "Dashboard group name")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dbl", "DashboardLive command")
    Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#op", "DashboardLive operator")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#page", "DashboardLive page")
	Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_GROUP_XML_KEY .. "#group", "DashboardLive pages group")
	Dashboard.compoundsXMLSchema:register(XMLValueType.BOOL, COMPOUND_GROUP_XML_KEY .. "#dblActiveWithoutImplement", "return 'true' without implement")
	Dashboard.compoundsXMLSchema:register(XMLValueType.VECTOR_N, COMPOUND_GROUP_XML_KEY .. "#dblAttacherJointIndices")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblJointSide", "joint filter: front or back")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblJointType", "joint filter: jointType")
	Dashboard.compoundsXMLSchema:register(XMLValueType.VECTOR_N, COMPOUND_GROUP_XML_KEY .. "#dblSelection")
	Dashboard.compoundsXMLSchema:register(XMLValueType.VECTOR_N, COMPOUND_GROUP_XML_KEY .. "#dblSelectionGroup")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblRidgeMarker", "Ridgemarker state")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblOption", "DBL Option")
	Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_GROUP_XML_KEY .. "#dblTrailer", "DBL Trailer")
	dbgprint("initSpecialization : DashboardLive compound group options registered", 2)

	local COMPOUND_ANIMATION_XML_KEY = "dashboardCompounds.animation(?)"
	AnimatedVehicle.registerAnimationXMLPaths(Dashboard.compoundsXMLSchema, COMPOUND_ANIMATION_XML_KEY)
	Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#slopeCompensationNodeIndex", "Index in the XML of the slope compensation node")
	Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#startSlopeCompensationLevel", "Start slope compensation level")
	Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#endSlopeCompensationLevel", "End slope compensation level")
	Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#wheelIndex", "Wheel index [1..n]")
	Dashboard.compoundsXMLSchema:register(XMLValueType.ANGLE, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#startSteeringAngle", "Start steering angle")
	Dashboard.compoundsXMLSchema:register(XMLValueType.ANGLE, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#endSteeringAngle", "End steering angle")
	Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#startBrakeFactor", "Start brake force factor")
	Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#endBrakeFactor", "End brake force factor")
	Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#startTorqueDirection", "Start torque direction")
	Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#endTorqueDirection", "End torque direction")
	Dashboard.compoundsXMLSchema:register(XMLValueType.NODE_INDEX, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#startReferencePoint", "Start reference point")
	Dashboard.compoundsXMLSchema:register(XMLValueType.NODE_INDEX, COMPOUND_ANIMATION_XML_KEY .. ".part(?)#endReferencePoint", "End reference point")
	dbgprint("initSpecialization : DashboardLive animation options registered", 2)
	
	local COMPOUND_XML_KEY
	for i = 1,4 do
		if i == 1 then COMPOUND_XML_KEY = "dashboardCompounds.dashboardCompound(?).dashboard(?)" end
		if i == 2 then COMPOUND_XML_KEY = "dashboardCompounds.dashboardCompound(?).dashboardLive.dashboard(?)" end
		if i == 3 then COMPOUND_XML_KEY = "dashboardCompounds.dashboardCompound(?).configuration(?).dashboard(?)" end
		if i == 4 then COMPOUND_XML_KEY = "dashboardCompounds.dashboardCompound(?).configuration(?).dashboardLive.dashboard(?)" end
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#cmd", "DashboardLive command")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#joints")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#jointSide", "joint filter: front or back")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#jointType", "joint filter: jointType")
		Dashboard.compoundsXMLSchema:register(XMLValueType.VECTOR_N, COMPOUND_XML_KEY .. "#selection")
		Dashboard.compoundsXMLSchema:register(XMLValueType.VECTOR_N, COMPOUND_XML_KEY .. "#selectionGroup")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#state", "state")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#stateText", "OBSOLETE: stateText")
		Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_XML_KEY .. "#trailer", "trailer number")
		Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_XML_KEY .. "#partition", "trailer partition")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#page", "choosen page")
		Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_XML_KEY .. "#group", "choosen page group")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#option", "Option")
		Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_XML_KEY .. "#scale", "Minimap minimum scale factor")
		Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_XML_KEY .. "#factor", "Factor")
		Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_XML_KEY .. "#min", "Minimum")
		Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_XML_KEY .. "#max", "Maximum")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#cond", "condition command")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#condValue", "condition value")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#default", "condition value")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#baseColorDarkMode", "Base color for dark mode")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#emitColorDarkMode", "Emit color for dark mode")
		Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_XML_KEY .. "#intensityDarkMode", "Intensity for dark mode")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#audioFile", "Path to audio file")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#audioName", "Unique name of sound sample")
		Dashboard.compoundsXMLSchema:register(XMLValueType.INT, COMPOUND_XML_KEY .. "#loop", "repeat sound n times")
		Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_XML_KEY .. "#volume", "sound volume")
		Dashboard.compoundsXMLSchema:register(XMLValueType.BOOL, COMPOUND_XML_KEY .. "#outside", "hearable from outside?")
		Dashboard.compoundsXMLSchema:register(XMLValueType.FLOAT, COMPOUND_XML_KEY .. "#distance", "hearable distance")
		
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#toStack", "save value to stack")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#calculate", "add stack value")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#fromStack", "subtract stack value")
		Dashboard.compoundsXMLSchema:register(XMLValueType.STRING, COMPOUND_XML_KEY .. "#toLog", "debug entry: print result to log, too")
	end
	dbgprint("initSpecialization : DashboardLive compound options registered", 2)
	
	local schemaSavegame = Vehicle.xmlSchemaSavegame
	local key = DashboardLive.MOD_NAME..".DashboardLive"
	schemaSavegame:register(XMLValueType.INT, "vehicles.vehicle(?)."..key..".groups.group(?)#actPage", "Active page", 1)
	schemaSavegame:register(XMLValueType.STRING, "vehicles.vehicle(?)."..key.."#orientation", "MiniMap orientation", "rotate")
	schemaSavegame:register(XMLValueType.FLOAT, "vehicles.vehicle(?)."..key.."#motorTemperature", "Motor Temperature", "20.0")
	schemaSavegame:register(XMLValueType.FLOAT, "vehicles.vehicle(?)."..key.."#leaveTime", "Timestamp when vehicle was left", "0.0")
	dbgprint("initSpecialization : DashboardLive savegame entries registered", 2)
end

function DashboardLive.registerEventListeners(vehicleType)
	SpecializationUtil.registerEventListener(vehicleType, "onLoad", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onPreLoad", DashboardLive)
    SpecializationUtil.registerEventListener(vehicleType, "onPostLoad", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onLoadFinished", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "saveToXMLFile", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onRegisterDashboardValueTypes", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onRegisterActionEvents", DashboardLive)
 	SpecializationUtil.registerEventListener(vehicleType, "onReadStream", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onWriteStream", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onReadUpdateStream", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onWriteUpdateStream", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onUpdate", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onUpdateTick", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onDraw", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onPostAttachImplement", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onPreDetachImplement", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onEnterVehicle", DashboardLive)
	SpecializationUtil.registerEventListener(vehicleType, "onLeaveVehicle", DashboardLive)
end

function DashboardLive.registerOverwrittenFunctions(vehicleType)
	SpecializationUtil.registerOverwrittenFunction(vehicleType, "loadDashboardGroupFromXML", DashboardLive.loadDashboardGroupFromXML)
	SpecializationUtil.registerOverwrittenFunction(vehicleType, "getIsDashboardGroupActive", DashboardLive.getIsDashboardGroupActive)
end

function DashboardLive:onPreLoad(savegame)
	self.spec_DashboardLive = self["spec_"..DashboardLive.MOD_NAME..".DashboardLive"]
	dbgprint("onPreLoad : "..self:getName(), 2)
	if DashboardLive.fontFixApplied == nil then
		DashboardLive.applyFontFix()
		DashboardLive.fontFixApplied = true
	end
end

function DashboardLive:onLoad(savegame)
	local spec = self.spec_DashboardLive
	dbgprint("onLoad : "..self:getName(), 2)
	
	-- management data
	spec.needsSyncServerToClient = false
	spec.needsSyncClientToServer = false
	spec.dirtyFlag = self:getNextDirtyFlag()
	spec.syncTimer = 0
	spec.maxPage = 1
	spec.actPageGroup = 1
	spec.maxPageGroup = 1
	spec.pageGroups = {}
	spec.pageGroups[1] = {}
	spec.pageGroups[1].pages = {}
	spec.pageGroups[1].pages[1] = true
	spec.pageGroups[1].actPage = 1
	spec.updateTimer = 0
	spec.compoundGroupsLoaded = false
	spec.isobusActive = false
		
	-- zoom data
	spec.zoomPerm = {}
	spec.fovLast = {}
	spec.zoomCount = 0
	
	--miniMap
	spec.zoomValue = 1
	spec.orientations = {"rotate", "north", "overview"}
	spec.orientation = "rotate"
	
	-- selector data
	spec.selectorActive = 0
	
	-- dark mode
	spec.darkModeExists = false
	spec.darkMode = false
	spec.darkModeLast = false
	spec.dashboardsNeedUpdate = false
	
	-- engine data
	spec.motorTemperature = 20
	spec.fanEnabled = false
	spec.fanEnabledLast = false
	spec.lastFuelUsage = 0
	spec.lastDefUsage = 0
	spec.lastAirUsage = 0
	spec.leaveTime = 0.0
	
	-- discharge state
	spec.currentDischargeState = 0
	spec.lastDischargeState = 0
	
	-- targetFillLevel
	spec.delayTime = 0
	
	-- stackData
	spec.stack = {}
end

function DashboardLive:onRegisterDashboardValueTypes()
	dbgprint("onRegisterDashboardValueTypes : "..self:getName(), 2)
	
	local dblValueType 
	-- page
	dblValueType = DashboardValueType.new("dbl", "page")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLivePage)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesPage)
	self:registerDashboardValueType(dblValueType)
	
	-- base
	dblValueType = DashboardValueType.new("dbl", "base")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveBase)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesBase)
	self:registerDashboardValueType(dblValueType)
	
	-- isobus
	dblValueType = DashboardValueType.new("dbl", "isobus")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveIsobus)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesIsobus)
	self:registerDashboardValueType(dblValueType)
	
	-- miniMap
	dblValueType = DashboardValueType.new("dbl", "miniMap")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveMiniMap)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesMiniMap)
	self:registerDashboardValueType(dblValueType)
	
	-- combine (includes realisticHarvesting)
	dblValueType = DashboardValueType.new("dbl", "combine")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveCombine)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesCombine)
	self:registerDashboardValueType(dblValueType)
	
	-- rda
	dblValueType = DashboardValueType.new("dbl", "rda")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveRDA)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesRDA)
	self:registerDashboardValueType(dblValueType)
	
	-- vca
	dblValueType = DashboardValueType.new("dbl", "vca")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveVCA)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesVCA)
	self:registerDashboardValueType(dblValueType)
	
	-- cruiseControl
	dblValueType = DashboardValueType.new("dbl", "cc")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveCC)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesCC)
	self:registerDashboardValueType(dblValueType)
	
	-- hlm
	dblValueType = DashboardValueType.new("dbl", "hlm")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveHLM)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesHLM)
	self:registerDashboardValueType(dblValueType)
	
	-- gps
	dblValueType = DashboardValueType.new("dbl", "gps")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveGPS)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesGPS)
	self:registerDashboardValueType(dblValueType)
	
	-- gpsLane
	dblValueType = DashboardValueType.new("dbl", "gpsLane")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveGPSLane)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesGPSNumbers)
	self:registerDashboardValueType(dblValueType)
	
	-- gpsWidth
	dblValueType = DashboardValueType.new("dbl", "gpsWidth")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveGPSWidth)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesGPSNumbers)
	self:registerDashboardValueType(dblValueType)
	
	-- ps
	dblValueType = DashboardValueType.new("dbl", "ps")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLivePS)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesPS)
	self:registerDashboardValueType(dblValueType)

	-- selection
	dblValueType = DashboardValueType.new("dbl", "selection")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveSelection)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesSelection)
	self:registerDashboardValueType(dblValueType)

	-- baler
	dblValueType = DashboardValueType.new("dbl", "baler")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveBaler)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesBaler)
	self:registerDashboardValueType(dblValueType)
	
	-- lock steering axle by Ifko|nator
	dblValueType = DashboardValueType.new("dbl", "lockSteeringAxle")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveLSA)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesLSA)
	self:registerDashboardValueType(dblValueType)
	
	-- combineXP by yumi
	dblValueType = DashboardValueType.new("dbl", "combineXP")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveCXP)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesCXP)
	self:registerDashboardValueType(dblValueType)
	
	-- frontLoader
	dblValueType = DashboardValueType.new("dbl", "frontLoader")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveFrontloader)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesFrontloader)
	self:registerDashboardValueType(dblValueType)
	
	-- movingTool
	dblValueType = DashboardValueType.new("dbl", "movingTool")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveMovingTool)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesMovingTool)
	self:registerDashboardValueType(dblValueType)
	
	-- animation
	dblValueType = DashboardValueType.new("dbl", "animation")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveAnimation)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesAnimation)
	self:registerDashboardValueType(dblValueType)
	
	-- precision Farming
	dblValueType = DashboardValueType.new("dbl", "precfarming")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLivePrecisionFarming)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesPrecisionFarming)
	self:registerDashboardValueType(dblValueType)
	
	-- CVTaddon
	dblValueType = DashboardValueType.new("dbl", "cvt")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveCVT)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesCVT)
	self:registerDashboardValueType(dblValueType)
	
	-- Realistic Damage System (RDS)
	dblValueType = DashboardValueType.new("dbl", "rds")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveRDS)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesRDS)
	self:registerDashboardValueType(dblValueType)
	
	-- realGPS (RGPS)
	dblValueType = DashboardValueType.new("dbl", "realGPS")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveRGPS)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesRGPS)
	self:registerDashboardValueType(dblValueType)

	-- Advanced Damage System (ADS)
	dblValueType = DashboardValueType.new("dbl", "ads")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveADS)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesADS)
	self:registerDashboardValueType(dblValueType)

	--[[ Realistic Harvesting (RHM)
	dblValueType = DashboardValueType.new("dbl", "rhm")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLiveRHM)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesRHM)
	self:registerDashboardValueType(dblValueType)
	--]]

	-- print
	dblValueType = DashboardValueType.new("dbl", "print")
	dblValueType:setXMLKey("vehicle.dashboard.dashboardLive")
	dblValueType:setValue(self, DashboardLive.getDashboardLivePrint)
	dblValueType:setAdditionalFunctions(DashboardLive.getDBLAttributesPrint)
	self:registerDashboardValueType(dblValueType)
end

function DashboardLive:onPostLoad(savegame)
    local spec = self.spec_DashboardLive
	dbgprint("onPostLoad : "..self:getName(), 2)

	-- Check if Mod GuidanceSteering exists
	spec.modGuidanceSteeringFound = self.spec_globalPositioningSystem ~= nil
	
	-- Check if Mod VCA exists
	spec.modVCAFound = self.vcaGetState ~= nil
	
	-- Check if Mod EV exists
	spec.modEVFound = FS25_EnhancedVehicle ~= nil and FS25_EnhancedVehicle.FS25_EnhancedVehicle ~= nil and FS25_EnhancedVehicle.FS25_EnhancedVehicle.onActionCall ~= nil
	
	-- Check if Mod SpeedControl exists
	spec.modSpeedControlFound = self.speedControl ~= nil 
	
	-- Check if Mod moreVehicleControls exists
	spec.modMVCFound = self.spec_moreVehicleControls ~= nil and self.spec_mvcDifferentials ~= nil

	-- Check if Mod DriveControl exists
	spec.modDCFound = self.spec_driveControl ~= nil

	-- Check if Mod FD_DriveTrain exists
	spec.modDTFound = self["spec_FS25_FD_Drivetrain.fdDrivetrain"] ~= nil
	
	--Check if Mod HeadlandManagement exists
	spec.modHLMFound = self.spec_HeadlandManagement ~= nil
	
	--Check if Mod realismAddonGearbox exists
	spec.modRAGBFound = self.processHandbrakeInput ~= nil and self.spec_realismAddon_gearbox ~= nil
	
	-- solve mod conflict with CameraZoomExtension by Ifko: detect if mod exists in the game
	spec.CZEexists = self.spec_cameraZoomExtension ~= nil

	DashboardLive.createDashboardPages(self)
end

--Check if Mod AdvancedDamageSystem exists and is active
local function adsManagesEngineTemperature(vehicle)
    -- Upcoming ADS versions
    if vehicle.getIsADSEngineTemperatureManaged ~= nil then
        return vehicle:getIsADSEngineTemperatureManaged()
    end

    -- Fallback for older ADS versions
    return vehicle.getIsADSExcluded ~= nil and not vehicle:getIsADSExcluded()
end	

function DashboardLive:onLoadFinished(savegame)
	local spec = self.spec_DashboardLive
	dbgprint("onLoadFinished : "..self:getName(), 2)
	if savegame ~= nil then
		dbgprint("onLoadFinished : loading saved data", 2)
		local xmlFile = savegame.xmlFile
		local key = savegame.key .."."..DashboardLive.MOD_NAME..".DashboardLive"		
		dbgprint("onLoadFinished : key = "..tostring(key), 1)
		dbgprint("onLoadFinished : maxPageGroup = "..tostring(spec.maxPageGroup), 1)
		for pg = 1, spec.maxPageGroup do
			local srchKey = key..string.format(".groups.group(%d)#actPage", pg - 1)
			dbgprint("onLoadFinished : srchKey = "..tostring(srchKey), 1)
			if spec.pageGroups[pg] ~= nil and spec.pageGroups[pg].actPage ~= nil then
				spec.pageGroups[pg].actPage = xmlFile:getValue(key..string.format(".groups.group(%d)#actPage", pg - 1), spec.pageGroups[pg].actPage)
				dbgprint("onLoadFinished : actPage set to "..tostring(spec.pageGroups[pg].actPage), 1)
			end
		end
		spec.orientation = xmlFile:getValue(key.."#orientation", spec.orientation)
		if not adsManagesEngineTemperature(self) then
			spec.motorTemperature = xmlFile:getValue(key.."#motorTemperature", spec.motorTemperature)
			spec.leaveTime = xmlFile:getValue(key.."#leaveTime", spec.leaveTime)
			local mspec = self.spec_motorized
			if mspec ~= nil then
				mspec.motorTemperature.value = spec.motorTemperature
			end
		end
		spec.dashboardsNeedUpdate = true
		dbgprint("onLoadFinished : Loaded data for "..self:getName(), 1)
	end
end

function DashboardLive:saveToXMLFile(xmlFile, key, usedModNames)
	dbgprint("saveToXMLFile", 2)
	local spec = self.spec_DashboardLive
	for pg = 1, spec.maxPageGroup do
		if spec.pageGroups[pg] ~= nil and spec.pageGroups[pg].actPage ~= nil then
			xmlFile:setValue(string.format(key..".groups.group(%d)#actPage", pg - 1), spec.pageGroups[pg].actPage)
		end
	end
	xmlFile:setValue(key.."#orientation", spec.orientation)
	if not adsManagesEngineTemperature(self) then
		xmlFile:setValue(key.."#motorTemperature", spec.motorTemperature)
		xmlFile:setValue(key.."#leaveTime", spec.leaveTime)
	end
	dbgprint("saveToXMLFile : saving data finished", 2)
end

-- modified and adapted giants code
function DashboardLive.loadIsobusCompoundFromXML(self, xmlFile, key, compound)
	dbgprint("loadIsobusCompoundFromXML: linkNode = "..tostring(compound.linkNode).." / key = "..tostring(key), 1)
	local dashboardXMLFile = XMLFile.load("IsobusCompoundXML", compound.filename, Dashboard.compoundsXMLSchema)
	if dashboardXMLFile ~= nil then
		local compoundKey
		dashboardXMLFile:iterate(key, function(_, _compoundKey)
			if dashboardXMLFile:getValue(_compoundKey .. "#name") == compound.name then
				compoundKey = _compoundKey
				return
			end
		end)

		if compoundKey ~= nil then
			dbgprint("loadIsobusCompoundFromXML: compoundKey = "..tostring(compoundKey), 2)
			local i3dFilename = dashboardXMLFile:getValue(compoundKey .. "#filename")
			if i3dFilename ~= nil then
				i3dFilename = compound.filepath .. i3dFilename
			else
				Logging.xmlWarning(dashboardXMLFile, "Missing filename for compound '%s'", compound.name)
				return false
			end
			
			dbgprint("loadIsobusCompoundFromXML: loading I3DFile", 2)
			local isobusTerminalNode = g_i3DManager:loadI3DFile(i3dFilename, false, false)
			dbgprint("loadIsobusCompoundFromXML: node = "..tostring(isobusTerminalNode), 2)
			
			link(compound.linkNode, isobusTerminalNode)
			setTranslation(isobusTerminalNode, 0, 0, 0)
			setRotation(isobusTerminalNode, 0, 0, 0)

			local components = {}
			for i=1, getNumOfChildren(isobusTerminalNode) do
				table.insert(components, {node=getChildAt(isobusTerminalNode, i - 1)})
			end
			dbgprint("loadIsobusCompoundFromXML: "..tostring(#components).." components created", 2)
			
			compound.i3dMappings = {}
			compound.i3dMappings = I3DUtil.loadI3DMapping(dashboardXMLFile, "dashboardCompounds", components, compound.i3dMappings, nil)
			local size = table.size(compound.i3dMappings)
			dbgprint("loadIsobusCompoundFromXML: "..tostring(size).." i3dMappings loaded from "..tostring(dashboardXMLFile.filename), 2)
			
			self:loadDashboardsFromXML(dashboardXMLFile, compoundKey, nil, components, compound.i3dMappings, isobusTerminalNode)
			dashboardXMLFile:delete()
			return true
		else
			Logging.xmlWarning(dashboardXMLFile, "Unable to find compound by name '%s'", compound.name)
			dashboardXMLFile:delete()
			return false
		end
	end

    return false
end
-- modified and adapted giants code

function DashboardLive:onPostAttachImplement(implement, inputJointDescIndex, jointDescIndex)
	-- implement - attacherJoint
	dbgprint("Implement "..implement:getFullName().." attached to "..self:getFullName().." at index "..tostring(jointDescIndex), 2)
	if implement.getAllowsLowering ~= nil then
		dbgprint("Implement is lowerable: "..tostring(implement:getAllowsLowering()), 2)
	end
	
	-- debug print
	if implement.spec_pickup ~= nil then
		dbgprint("Implement has pickup", 2)
	end
	
	-- ISOBUS
	local specDBL = self.spec_DashboardLive
	local specDB  = self.spec_dashboard
	local specISOBUS = implement.spec_DashboardIsobus
	
	if specISOBUS ~= nil and specISOBUS.implementIsobusPrepared then
		dbgprint("onPostAttachImplement: Implemt has ISOBUS terminal!", 1)
	end
	if specDBL.isobusNodes ~= nil then
		dbgprint("onPostAttachImplement: Vehicle ISOBUS preparation found!", 1)
	end
	
	if not specDBL.isobusActive and specISOBUS ~= nil and specISOBUS.implementIsobusPrepared and specDBL.isobusNodes ~= nil then
		local active = false
		dbgprint("onPostAttachImplement: loading ISOBUS terminals", 1)
		for _, isobusNode in pairs(specDBL.isobusNodes) do
			dbgprint("onPostAttachImplement: ISOBUS linkNode: "..tostring(isobusNode), 1)

			-- get compoundKey
			local compoundKey = "dashboardCompounds.dashboardCompound"
			
			-- build up compound
			local compound = {}
			compound.linkNode = isobusNode
			compound.filename = specISOBUS.baseDirectory..specISOBUS.xmlFilename
			compound.filepath = specISOBUS.baseDirectory
			compound.name = "ISOBUS"
			
			active = DashboardLive.loadIsobusCompoundFromXML(self, self.xmlFile, compoundKey, compound) or active
		end
		if active then
			self:updateDashboards(specDB.tickDashboards, 0, true)
			specDBL.isobusActive = true
			specISOBUS.isobusActive = true
		end
		specDBL.dashboardsNeedUpdate = true
	end
end

function DashboardLive:onPreDetachImplement(implement)
	local spec = self.spec_DashboardLive
	dbgprint("Implement "..implement.object:getFullName().." detached", 2)
	local specISOBUS = implement.object.spec_DashboardIsobus
	
	if spec.isobusActive and specISOBUS ~= nil and specISOBUS.isobusActive then	
		for _, isobusNode in pairs(spec.isobusNodes) do
			local node = getChildAt(isobusNode, 0)
			unlink(node)
			spec.dashboardsNeedUpdate = true
			spec.isobusActive = false
			specISOBUS.isobusActive = false
		end
	end
end

function DashboardLive:onLeaveVehicle()
	dbgprint("onLeaveVehicle", 2)
	local spec = self.spec_DashboardLive
	local mspec = self.spec_motorized
	if mspec ~= nil and not adsManagesEngineTemperature(self) then
		local leaveTime = g_currentMission.environment.dayTime
		spec.leaveTime = leaveTime
		dbgprint("onLeaveVehicle: leaveTime = "..tostring(spec.leaveTime), 2)
		spec.needsSyncClientToServer = true
	end
end

function DashboardLive:onEnterVehicle()
	dbgprint("onEnterVehicle", 2)
	local spec = self.spec_DashboardLive
	local mspec = self.spec_motorized
	local coolingPerMS = 0.00001944 -- 70°C in one hour
	if mspec ~= nil and not adsManagesEngineTemperature(self) then
		local enterTime = g_currentMission.environment.dayTime
		local leaveTime = spec.leaveTime ~= 0 and spec.leaveTime or enterTime
		
		local diffTime = enterTime - leaveTime
		if diffTime < 0 then
			diffTime = diffTime + (24 * 60 * 60 * 1000)
		end

		dbgprint("onEnterVehicle: mspec.motorTemperature.value = "..tostring(mspec.motorTemperature.value), 2)
		dbgprint("onEnterVehicle: spec.motorTemperature = "..tostring(spec.motorTemperature), 2)
		local lastTemp = mspec.motorTemperature.value or spec.motorTemperature
		local outsideTemp = g_currentMission.environment.weather:getCurrentTemperature()
		dbgprint("onEnterVehicle: outsideTemp = "..tostring(outsideTemp), 2)
		dbgprint("onEnterVehicle: lastTemp = "..tostring(lastTemp), 2)
		dbgprint("onEnterVehicle: diffTime = "..tostring(diffTime), 2)
		
		if self.getIsMotorStarted ~= nil and self:getIsMotorStarted() then -- motor is on --> heating up
			mspec.motorTemperature.value = math.min(lastTemp + mspec.motorTemperature.heatingPerMS * diffTime, mspec.motorFan.enableTemperature + math.random(0, 5))
		else -- motor is off --> cooling down
			mspec.motorTemperature.value = math.max(lastTemp - coolingPerMS * diffTime, outsideTemp)
		end
		dbgprint("onEnterVehicle: newTemp = "..tostring(mspec.motorTemperature.value), 2)
	end	
end	
	
function DashboardLive.createDashboardPages(self)
	local spec = self.spec_DashboardLive
    local dashboard = self.spec_dashboard
    
    for _, group in pairs(dashboard.groups) do
    	if group.dblPage ~= nil then
			spec.maxPageGroup = math.max(spec.maxPageGroup, group.dblPageGroup)
			if type(group.dblPage) == "number" then
				spec.maxPage = math.max(spec.maxPage, group.dblPage)
			elseif type(group.dblPage) == "string" then
				spec.maxPage = math.max(spec.maxPage, unpack(string.getVector(group.dblPage)))
			end
    		if spec.pageGroups[group.dblPageGroup] == nil then 
    			spec.pageGroups[group.dblPageGroup] = {}
    		end
    		if spec.pageGroups[group.dblPageGroup].pages == nil then
    			spec.pageGroups[group.dblPageGroup].pages = {}
    		end
    		if spec.pageGroups[group.dblPageGroup].actPage == nil then
    			spec.pageGroups[group.dblPageGroup].actPage = 1
    		end
    		if type(group.dblPage) == "number" then
    			spec.pageGroups[group.dblPageGroup].pages[group.dblPage] = true
    		elseif type(group.dblPage) == "string" then
    			for _, page in pairs(string.getVector(group.dblPage)) do
    				spec.pageGroups[group.dblPageGroup].pages[page] = true
    			end
    		end
    		dbgprint("createDashboardPages : pages found in group "..group.name, 2)
    		dbgprint("createDashboardPages : maxPageGroup set to "..tostring(spec.maxPageGroup), 2)
    		dbgprint("createDashboardPages : maxPage set to "..tostring(spec.maxPage), 2)
    	else
    		dbgprint("createDashboardPages : no pages found in group "..group.name, 2)
    	end
    end
    if spec ~= nil then dbgprint_r(spec.pageGroups, 4, 3) end
end

-- Network stuff to synchronize engine data not synced by the game itself

function DashboardLive:onReadStream(streamId, connection)
	local spec = self.spec_DashboardLive
	dbgprint("onReadStream : Read data for "..self:getName(), 2)
	spec.motorTemperature = streamReadFloat32(streamId)
	spec.fanEnabled = streamReadBool(streamId)
	spec.lastFuelUsage = streamReadFloat32(streamId)
	spec.lastDefUsage = streamReadFloat32(streamId)
	spec.lastAirUsage = streamReadFloat32(streamId)
	dbgprint("onReadStream: spec.motorTemperature = "..tostring(spec.motorTemperature), 2)
		
	dbgprint("onReadStream : maxPageGroup = "..tostring(spec.maxPageGroup), 2)
	for pg = 1, spec.maxPageGroup do
		local actPage = streamReadInt8(streamId)
		dbgprint("onReadStream : actPage read = "..tostring(actPage), 2)
		if actPage ~= 0 then 
			if spec.pageGroups[pg] ~= nil then			    		
				spec.pageGroups[pg].actPage = actPage
			end
		end
	end
	spec.orientation = streamReadString(streamId)
	spec.leaveTime = streamReadFloat32(streamId)
	spec.dashboardsNeedUpdate = true
end

function DashboardLive:onWriteStream(streamId, connection)
	local spec = self.spec_DashboardLive
	dbgprint("onWriteStream : Send data for "..self:getName(), 2)
	streamWriteFloat32(streamId, spec.motorTemperature)
	streamWriteBool(streamId, spec.fanEnabled)
	streamWriteFloat32(streamId, spec.lastFuelUsage)
	streamWriteFloat32(streamId, spec.lastDefUsage)
	streamWriteFloat32(streamId, spec.lastAirUsage)
	dbgprint("onWriteStream: spec.motorTemperature = "..tostring(spec.motorTemperature), 2)
	
	dbgprint("onWriteStream : maxPageGroup = "..tostring(spec.maxPageGroup), 2)
	for pg = 1, spec.maxPageGroup do
		local actPage = spec.pageGroups[pg] ~= nil and spec.pageGroups[pg].actPage ~= nil and spec.pageGroups[pg].actPage or 0
		streamWriteInt8(streamId, actPage)
		dbgprint("onWriteStream : actPage sent = "..tostring(actPage), 2)
	end
	streamWriteString(streamId, spec.orientation or "rotate")
	streamWriteFloat32(streamId, spec.leaveTime)
end

function DashboardLive:onReadUpdateStream(streamId, timestamp, connection)
	if connection:getIsServer() then
		local spec = self.spec_DashboardLive
		if streamReadBool(streamId) then
			dbgprint("onReadUpdateStream : Read data for "..self:getName(), 4)
			spec.motorTemperature = streamReadFloat32(streamId)
			spec.fanEnabled = streamReadBool(streamId)
			spec.lastFuelUsage = streamReadFloat32(streamId)
			spec.lastDefUsage = streamReadFloat32(streamId)
			spec.lastAirUsage = streamReadFloat32(streamId)
			spec.currentDischargeState = streamReadInt8(streamId)
		end
	end
end

function DashboardLive:onWriteUpdateStream(streamId, connection, dirtyMask)
	if not connection:getIsServer() then
		local spec = self.spec_DashboardLive
		if streamWriteBool(streamId, bitAND(dirtyMask, spec.dirtyFlag) ~= 0) then
			dbgprint("onWriteUpdateStream : Send data for "..self:getName(), 4)
			streamWriteFloat32(streamId, spec.motorTemperature)
			streamWriteBool(streamId, spec.fanEnabled)
			streamWriteFloat32(streamId, spec.lastFuelUsage)
			streamWriteFloat32(streamId, spec.lastDefUsage)
			streamWriteFloat32(streamId, spec.lastAirUsage)
			streamWriteInt8(streamId, spec.currentDischargeState)
			self.spec_motorized.motorTemperature.valueSend = spec.motorTemperature
		end
	end
end
	
-- inputBindings / inputActions
	
function DashboardLive:onRegisterActionEvents(isActiveForInput, isActiveForInputIgnoreSelection)
	dbgprint("onRegisterActionEvents", 4)
	if self.isClient then
		local spec = self.spec_DashboardLive
		if spec ~= nil then
			spec.actionEvents = {} 
			local actionEventId
			local sp = spec.maxPage > 1
			local sg = spec.maxPageGroup > 1
			if sg then
				-- Syntax: self:addActionEvent(actionEventsTable, inputAction, target, newCallback, triggerUp, triggerDown, triggerAlways, startActive, callbackState, customIconName, ignoreCollisions, reportAnyDeviceCollision)
				_, actionEventId = self:addActionEvent(spec.actionEvents, 'DBL_PAGEGRPUP', self, DashboardLive.CHANGEPAGE, false, true, false, true)
				g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_NORMAL)
				g_inputBinding:setActionEventTextVisibility(actionEventId, sg)
				_, actionEventId = self:addActionEvent(spec.actionEvents, 'DBL_PAGEGRPDN', self, DashboardLive.CHANGEPAGE, false, true, false, true)
				g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_NORMAL)
				g_inputBinding:setActionEventTextVisibility(actionEventId, sg)
			end
			if sp then
				_, actionEventId = self:addActionEvent(spec.actionEvents, 'DBL_PAGEUP', self, DashboardLive.CHANGEPAGE, false, true, false, true)
				g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_NORMAL)
				g_inputBinding:setActionEventTextVisibility(actionEventId, sp)
				_, actionEventId = self:addActionEvent(spec.actionEvents, 'DBL_PAGEDN', self, DashboardLive.CHANGEPAGE, false, true, false, true)
				g_inputBinding:setActionEventTextPriority(actionEventId, GS_PRIO_NORMAL)
				g_inputBinding:setActionEventTextVisibility(actionEventId, sp)
			end

			-- solve mod conflict with CameraZoomExtension by Ifko: disable temporary zoom of dbl
			if not spec.CZEexists then
				self:addActionEvent(spec.actionEvents, 'DBL_ZOOM', self, DashboardLive.ZOOM, true, true, false, true)	
			end
			self:addActionEvent(spec.actionEvents, 'DBL_ZOOM_PERM', self, DashboardLive.ZOOM, false, true, false, true)
			self:addActionEvent(spec.actionEvents, 'DBL_HUDVISIBILITY_FULL', self, DashboardLive.HUDVISIBILITY, false, true, false, true)
			self:addActionEvent(spec.actionEvents, 'DBL_HUDVISIBILITY_PART', self, DashboardLive.HUDVISIBILITY, false, true, false, true)
			self:addActionEvent(spec.actionEvents, 'DBL_MAPORIENTATION', self, DashboardLive.MAPORIENTATION, false, true, false, true)	
			self:addActionEvent(spec.actionEvents, 'DBL_RADIO_VOL_UP', self, DashboardLive.RADIO, false, true, false, true)
			self:addActionEvent(spec.actionEvents, 'DBL_RADIO_VOL_DOWN', self, DashboardLive.RADIO, false, true, false, true)
			self:addActionEvent(spec.actionEvents, 'DBL_RESETPARKBRAKE', self, DashboardLive.RESETPARKBRAKE, false, true, false, true)
			if spec.darkModeExists then
				self:addActionEvent(spec.actionEvents, 'DBL_DARKMODE', self, DashboardLive.DARKMODE, false, true, false, true)		
			end
		end
	end
end

function DashboardLive:CHANGEPAGE(actionName, keyStatus)
	dbgprint("CHANGEPAGE: "..tostring(actionName), 2)
	--local spec = self.spec_DashboardLive doesn't work reliably with actions, Giants alone knows why...
	local spec = g_currentMission.hud.controlledVehicle.spec_DashboardLive
	if actionName == "DBL_PAGEGRPUP" then
		local pageGroupNum = spec.actPageGroup + 1
		while spec.pageGroups[pageGroupNum] == nil do
			pageGroupNum = pageGroupNum + 1
			if pageGroupNum > spec.maxPageGroup then pageGroupNum = 1 end
		end
		spec.actPageGroup = pageGroupNum
		dbgprint("CHANGEPAGE : NewPageGroup = "..tostring(spec.actPageGroup), 2)
	end
	if actionName == "DBL_PAGEGRPDN" then
		local pageGroupNum = spec.actPageGroup - 1
		while spec.pageGroups[pageGroupNum] == nil do
			pageGroupNum = pageGroupNum - 1
			if pageGroupNum < 1 then pageGroupNum = spec.maxPageGroup end
		end
		spec.actPageGroup = pageGroupNum
		dbgprint("CHANGEPAGE : NewPageGroup = "..tostring(spec.actPageGroup), 2)
	end
	if actionName == "DBL_PAGEUP" then
		local pageNum = spec.pageGroups[spec.actPageGroup].actPage or 1
		pageNum = pageNum + 1
		while not spec.pageGroups[spec.actPageGroup].pages[pageNum] do
			pageNum = pageNum + 1
			if pageNum > spec.maxPage then pageNum = 1 end
		end
		dbgprint("CHANGEPAGE : NewPage = "..tostring(spec.pageGroups[spec.actPageGroup].actPage), 2)
		spec.pageGroups[spec.actPageGroup].actPage = pageNum
	end
	if actionName == "DBL_PAGEDN" then
		local pageNum = spec.pageGroups[spec.actPageGroup].actPage or spec.maxPage
		pageNum = pageNum - 1
		while not spec.pageGroups[spec.actPageGroup].pages[pageNum] do
			pageNum = pageNum - 1
			if pageNum < 1 then pageNum = spec.maxPage end
		end
		spec.pageGroups[spec.actPageGroup].actPage = pageNum
		dbgprint("CHANGEPAGE : NewPage = "..tostring(spec.pageGroups[spec.actPageGroup].actPage), 2)
	end
	spec.dashboardsNeedUpdate = true
	spec.needsSyncClientToServer = true
end

function DashboardLive:MAPORIENTATION(actionName, keyStatus)
	dbgprint("MAPORIENTATION: "..tostring(actionName), 2)
	--	local spec = self.spec_DashboardLive doesn't work reliably with actions, Giants alone knows why...
	local spec = g_currentMission.hud.controlledVehicle.spec_DashboardLive
	local index = 1
	while spec.orientation ~= spec.orientations[index] do
		index = index + 1
		if spec.orientations[index] == nil then
			Logging.xmlFatal(self.xmlFile, "Map orientation mismatch")
			break
		end
	end
	index = index + 1
	if spec.orientations[index] == nil then index = 1 end
	spec.orientation = spec.orientations[index]
	dbgprint("MAPORIENTATION: set to "..tostring(spec.orientation), 2)
	spec.pageChange = true
	spec.needsSyncClientToServer = true
end

function DashboardLive:ZOOM(actionName, keyStatus)
	dbgprint("ZOOM: "..tostring(actionName), 2)
	dbgprint("ZOOM: keyStatus = "..tostring(keyStatus), 2)	
--	local spec = self.spec_DashboardLive doesn't work reliably with actions, Giants alone knows why...
	local spec = g_currentMission.hud.controlledVehicle.spec_DashboardLive
	local actCamNode = g_cameraManager.activeCameraNode
	local zoomPressed = keyStatus == 1 and actionName == "DBL_ZOOM"
	
	if actionName == "DBL_ZOOM_PERM" then
		if spec.zoomPerm[actCamNode] == nil then 
			spec.zoomPerm[actCamNode] = false 
		end
		spec.zoomPerm[actCamNode] = not spec.zoomPerm[actCamNode]
		-- solve mod conflict with CameraZoomExtension by Ifko: disable Ifko's zoom while DBLs permanent zoom is active
		if spec.CZEexists then
			if spec.zoomPerm[actCamNode] then
				spec.zoomCount = spec.zoomCount + 1
				SpecializationUtil.removeEventListener(g_currentMission.hud.controlledVehicle, "onUpdate", FS25_cameraZoomExtension.CameraZoomExtension)
			else
				spec.zoomCount = spec.zoomCount - 1
				if spec.zoomCount == 0 then
					SpecializationUtil.registerEventListener(g_currentMission.hud.controlledVehicle, "onUpdate", FS25_cameraZoomExtension.CameraZoomExtension)
				end
			end
		end
	end
	
	-- zoom
	
	if zoomPressed or spec.zoomPerm[actCamNode] then
		dbgprint("ZOOM : Zooming in", 2)
		if spec.fovLast[actCamNode] == nil then
			spec.fovLast[actCamNode] = math.deg(getFovY(actCamNode))
			dbgprint("ZOOM : setting fovLast to "..tostring(spec.fovLast[actCamNode]), 2)
		end
		if spec.fovLast[actCamNode] ~= nil then
			setFovY(actCamNode, math.rad(20))
		end
				
	elseif not zoomPressed and not spec.zoomPerm[actCamNode] then
		dbgprint("ZOOM : Zooming out", 2)
		if spec.fovLast[actCamNode] == nil then 
			spec.fovLast[actCamNode] = 50 
			dbgprint("ZOOM :: ERROR: zoom is active, but fovLast not set! Falling back to 50", 1)
		end
		dbgprint("ZOOM : setting fov to "..tostring(spec.fovLast[actCamNode]), 2)
		setFovY(g_cameraManager.activeCameraNode, math.rad(spec.fovLast[actCamNode]))
		spec.fovLast[actCamNode] = nil
	end
end

function DashboardLive:HUDVISIBILITY(actionName, keyStatus)
	dbgprint("HUDVISIBILITY", 2)
	--	local spec = self.spec_DashboardLive doesn't work reliably with actions, Giants alone knows why...
	if actionName == "DBL_HUDVISIBILITY_PART" then
		DashboardLive.vis_partly =  g_currentMission.hud:getIsVisible()
		g_currentMission.hud:setIsVisible(not DashboardLive.vis_partly)
	elseif actionName == "DBL_HUDVISIBILITY_FULL" then
		DashboardLive.vis_partly = false
		g_currentMission.hud:consoleCommandToggleVisibility()
	end
end

function DashboardLive:DARKMODE(actionName, keyStatus)
	dbgprint("DARKMODE", 2)
	--	local spec = self.spec_DashboardLive doesn't work reliably with actions, Giants alone knows why...
	local spec = g_currentMission.hud.controlledVehicle.spec_DashboardLive
	if spec.darkMode == spec.darkModeLast then
		spec.darkMode = not spec.darkMode
	else
		dbgprint("Toggle Dark Mode: Skipped because last status was not synchronized completely", 1)
	end
	spec.dashboardsNeedUpdate = true
	dbgprint("DARKMODE: set to "..tostring(spec.darkMode), 2)
end

function DashboardLive:RADIO(actionName, keyStatus)
	dbgprint("RADIO", 2)
	local volume = g_gameSettings:getValue("radioVolume")
	if actionName == "DBL_RADIO_VOL_UP" then
		volume = volume + 0.1
		if volume > 0.9 then volume = 1 end
	elseif actionName == "DBL_RADIO_VOL_DOWN" then
		volume = volume - 0.1
		if volume < 0.1 then volume = 0 end
	end
	g_gameSettings:setValue("radioVolume", volume, true)
	g_soundMixer:setAudioGroupVolumeFactor(4, volume)
	dbgprint("RADIO: Volume set to "..tostring(volume), 1)
end

function DashboardLive:RESETPARKBRAKE(actionName, keyStatus)
	dbgprint("RESETPARKBRAKE", 2)
	local spec = self.spec_DashboardLive
	if spec.modVCAFound then
		dbgprint("RESETPARKBRAKE: VCA", 2)
		self:vcaSetState("handbrake", false)
	end
	if spec.modEVFound and self.vData ~= nil then
		dbgprint("RESETPARKBRAKE: EV", 2)
		self.vData.want[13] = false
	end
	if spec.modRAGBFound then
		dbgprint("RESETPARKBRAKE: RAGB", 2)
		self:processHandbrakeInput(false)
	end
	if spec.modMVCFound and FS25_moreVehicleControls ~= nil then
		dbgprint("RESETPARKBRAKE: MVC", 2)
		self.spec_moreVehicleControls.handbrake = false
		if g_server ~= nil then
            g_server:broadcastEvent(FS25_moreVehicleControls.MVCHandbrakeEvent.new(self, false), nil, nil, self)
        else
            g_client:getServerConnection():sendEvent(FS25_moreVehicleControls.MVCHandbrakeEvent.new(self, false))
        end
	end
end
	
-- Main script
-- ===========

-- Debug stuff

-- Supporting functions

local function trim(text, textLength, alignment)
	dbgprint("trim: text = "..tostring(text).." / alignment = "..tostring(alignment), 4)
	text = text or " "

	-- converter
	local ch_Ae = string.char(195, 132)
	local ch_Oe = string.char(195, 150)
	local ch_Ue = string.char(195, 156)
	local ch_ae = string.char(195, 164)
	local ch_oe = string.char(195, 182)
	local ch_ue = string.char(195, 188)
	text = string.gsub(text, ch_Ae, "Ae")
	text = string.gsub(text, ch_Oe, "Oe")
	text = string.gsub(text, ch_Ue, "Ue")
	text = string.gsub(text, ch_ae, "ae")
	text = string.gsub(text, ch_oe, "oe")
	text = string.gsub(text, ch_ue, "ue")
	
	dbgprint("trim: converted text = "..tostring(text), 4)
	
	local l = string.len(text)
	if l == textLength then
		return text
	elseif l < textLength then
		local diff = textLength - l
		local newText	 
		if alignment == RenderText.ALIGN_LEFT then
			newText = text..string.rep(" ", math.floor(diff))
		elseif alignment == RenderText.ALIGN_RIGHT then
			newText = string.rep(" ", math.floor(diff))..text
		else
			newText = string.rep(" ", math.floor(diff/2))..text..string.rep(" ", math.floor(diff/2))
		end
		if string.len(newText) < textLength then
			newText = newText .. " "
		end
		return newText
	elseif l > textLength then
		return string.sub(text, 1, textLength)
	end
end

local function lower(text)
	if text ~= nil then
		return string.lower(text)
	else
		return nil
	end
end

local function findSpecialization(device, specName, iteration, iterationStep)
	iterationStep = iterationStep or 0 -- initialization
	
	if (iteration == nil or iteration == iterationStep) and device ~= nil and device[specName] ~= nil then
		return device[specName], device
		
	elseif (iteration == nil or iterationStep < iteration) and device ~= nil and device.getAttachedImplements ~= nil then
		local implements = device:getAttachedImplements()
		for _,implement in pairs(implements) do
			local spec, device = findSpecialization(implement.object, specName, iteration, iterationStep + 1)
			if spec ~= nil then 
				return spec, device
			end
		end
	else 
		return nil, nil
	end
end

local function findLastSpecialization(device, specName, lastDeviceSpec, lastDevice)
	if device ~= nil and device[specName] ~= nil then
		lastDeviceSpec, lastDevice = device[specName], device
	end
	if device ~= nil and device.getAttachedImplements ~= nil then
		local implements = device:getAttachedImplements()
		for _,implement in pairs(implements) do
			lastDeviceSpec, lastDevice = findLastSpecialization(implement.object, specName, lastDeviceSpec, lastDevice)
		end
	end
	return lastDeviceSpec, lastDevice
end

local function findPTOStatus(device)
	if device ~= nil and device.getIsPowerTakeOffActive ~= nil and device:getIsPowerTakeOffActive() then
		return true
	elseif device.getAttachedImplements ~= nil then
		local implements = device:getAttachedImplements()
		for _,implement in pairs(implements) do
			local device = implement.object
			return findPTOStatus(device)
		end
		return false
	else 
		return false
	end
end

-- recursive search through all attached vehicles including rootVehicle
-- usage: call getIndexOfActiveImplement(rootVehicle)
local function getIndexOfActiveImplement(rootVehicle, level)
	
	local level = level or 1
	local returnVal = 0
	local returnSign = 1
	
	if rootVehicle ~= nil and not rootVehicle:getIsActiveForInput() and rootVehicle.spec_attacherJoints ~= nil and rootVehicle.spec_attacherJoints.attacherJoints ~= nil and rootVehicle.steeringAxleNode ~= nil then
	
		for _,impl in pairs(rootVehicle.spec_attacherJoints.attachedImplements) do
			
			-- called from rootVehicle
			if level == 1 then
				local jointDescIndex = impl.jointDescIndex
				local jointDesc = rootVehicle.spec_attacherJoints.attacherJoints[jointDescIndex]
				local wx, wy, wz = getWorldTranslation(jointDesc.jointTransform)
				local _, _, lz = worldToLocal(rootVehicle.steeringAxleNode, wx, wy, wz)
				if lz > 0 then 
					returnSign = 1
				else 
					returnSign = -1
				end 
			end
			
			if impl.object:getIsActiveForInput() then
				returnVal = level
			else
				returnVal = getIndexOfActiveImplement(impl.object, level+1)
			end
			-- found active implement? --> exit recursion
			if returnVal ~= 0 then break end
		
		end		
	end

	return returnVal * returnSign
end

local function getChoosenFillLevelState(device, ftPartition, ftType)
	local fillLevel = {abs = nil, pct = nil, max = nil, maxKg = nil, absKg = nil, pctKg = nil}
	local fillUnits = device:getFillUnits() or {}
	dbgprint("getChoosenFillLevelState: fillUnits = "..tostring(fillUnits), 4)
	
	for i = 1,#fillUnits do
		if ftPartition ~= 0 then i = ftPartition end
		local fillUnit = device:getFillUnitByIndex(i)
		dbgprint("getChoosenFillLevelState: fillUnit = "..tostring(fillUnit), 4)
		if fillUnit == nil then break end
		
		local ftIndex = device:getFillUnitFillType(i)
		local ftCategory = g_fillTypeManager.categoryNameToFillTypes[ftType]
		if ftType == "ALL" or ftIndex == g_fillTypeManager.nameToIndex[ftType] or ftCategory ~= nil and ftCategory[ftIndex] then
			if fillLevel.pct == nil then fillLevel.pct, fillLevel.abs, fillLevel.max, fillLevel.absKg = 0, 0, 0, 0 end
			-- we cannot just sum up percentages... 50% + 50% <> 100%
			--fillLevel.pct = fillLevel.pct + device:getFillUnitFillLevelPercentage(i)
			fillLevel.abs = fillLevel.abs + device:getFillUnitFillLevel(i)
			fillLevel.max = fillLevel.max + device:getFillUnitCapacity(i)
			-- so lets calculate it on our own.
			if fillLevel.max > 0 then
				fillLevel.pct = fillLevel.abs / fillLevel.max
			end
			local fillTypeDesc = g_fillTypeManager:getFillTypeByIndex(ftIndex)
			if fillTypeDesc ~= nil then
				fillLevel.absKg = fillLevel.absKg + device:getFillUnitFillLevel(i) * fillTypeDesc.massPerLiter * 1000
			else
				fillLevel.absKg = fillLevel.absKg + device:getFillUnitFillLevel(i)
			end
		end
		if ftPartition ~= 0 then break end
	end
	return fillLevel
end

local function getChoosenAttacherState(device, ftType)
	local fillLevel = {abs = nil, pct = nil, max = nil, maxKg = nil, absKg = nil, pctKg = nil}
	local fillUnits = device.spec_dynamicMountAttacher.dynamicMountedObjects or {}
	dbgprint("getChoosenAttacherState: fillUnits = "..tostring(fillUnits), 4)
	
	for _,fillUnit in pairs(fillUnits) do
		dbgprint("getChoosenFillLevelState: fillUnit = "..tostring(fillUnit), 4)
		if fillUnit == nil then break end
		
		local ftIndex = fillUnit.fillType
		local ftCategory = g_fillTypeManager.categoryNameToFillTypes[ftType]
		if ftType == "ALL" or ftIndex == g_fillTypeManager.nameToIndex[ftType] or ftCategory ~= nil and ftCategory[ftIndex] then
			if fillLevel.pct == nil then fillLevel.pct, fillLevel.abs, fillLevel.max, fillLevel.absKg = 0, 0, 0, 0 end
			-- we cannot just sum up percentages... 50% + 50% <> 100%
			--fillLevel.pct = fillLevel.pct + device:getFillUnitFillLevelPercentage(i)
			fillLevel.abs = fillUnit.fillLevel ~= nil and fillLevel.abs + fillUnit.fillLevel or fillLevel.abs
			fillLevel.max = fillUnit.fillLevel ~= nil and fillLevel.max + fillUnit.fillLevel or fillLevel.max
			-- so lets calculate it on our own. (so we should not have a divide by zero problem...)
			fillLevel.pct = fillLevel.max ~= 0 and fillLevel.abs / fillLevel.max or 0
			local fillTypeDesc = g_fillTypeManager:getFillTypeByIndex(ftIndex)
			if fillTypeDesc ~= nil then
				fillLevel.absKg = fillUnit.fillLevel ~= nil and fillLevel.absKg + fillUnit.fillLevel * fillTypeDesc.massPerLiter * 1000 or fillLevel.absKg
			else
				fillLevel.absKg = fillUnit.fillLevel ~= nil and fillLevel.absKg + fillUnit.fillLevel or fillLevel.absKg
			end
		end
	end
	return fillLevel
end

--[[ 
local function recursiveTrailerSearch(vehicle, trailer, step)
	dbgprint("recursiveTrailerSearch", 4)
	local _, specVehicle = findSpecialization(vehicle, "spec_fillUnit", trailer)
	return specVehicle
end
--]]

-- returns fillLevel {pct, abs, max, absKg}
-- param vehicle - vehicle reference
-- param ftIndex - index of fillVolume: 1 - root/first trailer/implement, 2 - first/second trailer/implement, 3 - root/first and first/second trailer or implement
-- param ftType  - fillType
local function getFillLevelTable(vehicle, ftIndex, ftPartition, ftType)
	dbgprint("getFillLevelTable", 4)
	local fillLevelTable = {abs = nil, pct = nil, max = nil, maxKg = nil, absKg = nil, pctKg = nil}
	
	if ftType == nil then ftType = "ALL" end
	
	if ftType ~= "ALL" and g_fillTypeManager.nameToIndex[ftType] == nil and g_fillTypeManager.nameToCategoryIndex[ftType] == nil then
		Logging.xmlWarning(vehicle.xmlFile, "Given fillType "..tostring(ftType).." not known!")
		return fillLevelTable
	end
	
	local _, device = findSpecialization(vehicle, "spec_fillUnit", ftIndex)
	if device ~= nil then
		fillLevelTable = getChoosenFillLevelState(device, ftPartition, ftType)
	else
		_, device = findSpecialization(vehicle, "spec_dynamicMountAttacher", ftIndex)
		if device ~= nil then 
			fillLevelTable = getChoosenAttacherState(device, ftType)
		end
	end
	return fillLevelTable
end

local function recursiveCheck(implement, checkFunc, search, getCheckedImplement, iteration, iterationStep)
	if implement.object == nil then return false end
	
	if type(search)=="number" then 
		iteration = search
		search = false
	elseif iteration == nil then
		search = true
	end
	
	iterationStep = iterationStep or 0 -- only implements here, so we start at 0
	dbgprint("recursiveCheck : iteration: "..tostring(iteration), 4)
	
	local checkResult = false
	local checkFuncOrig = checkFunc
	if type(checkFunc)=="string" then
		checkFunc = implement.object[checkFunc]
	end
	if search or iterationStep == iteration then checkResult = checkFunc ~= nil and checkFunc(implement.object, false) end
	local returnImplement = checkResult and implement or nil
	
	if not checkResult and implement.object.spec_attacherJoints ~= nil and (search or iterationStep < iteration) and (iteration == nil or iterationStep < iteration) then
		local attachedImplements = implement.object.spec_attacherJoints.attachedImplements
		if attachedImplements ~= nil and attachedImplements[1]~=nil then 
			checkResult, returnImplement = recursiveCheck(attachedImplements[1], checkFuncOrig, search, getCheckedImplement, iteration, iterationStep + 1)
		end
	end
	if getCheckedImplement then
		return checkResult, returnImplement
	else
		return checkResult
	end
end

local function getIsFoldable(device)
	local spec = device.spec_foldable
	return spec ~= nil and spec.foldingParts ~= nil and #spec.foldingParts > 0
end

--[[ 
-- from ExtendedSprayerHUDExtension - can be accessed directly?
local function getFillTypeSourceVehicle(sprayer)
    -- check the valid sprayer if he has a fill type source to consume from, otherwise hide the display
    if sprayer:getFillUnitFillLevel(sprayer:getSprayerFillUnitIndex()) <= 0 then
        local spec = sprayer.spec_sprayer
        for _, supportedSprayType in ipairs(spec.supportedSprayTypes) do
            for _, src in ipairs(spec.fillTypeSources[supportedSprayType]) do
                local vehicle = src.vehicle
                if vehicle:getFillUnitFillType(src.fillUnitIndex) == supportedSprayType and vehicle:getFillUnitFillLevel(src.fillUnitIndex) > 0 then
                    return vehicle, src.fillUnitIndex
                end
            end
        end
    end

    return sprayer, sprayer:getSprayerFillUnitIndex()
end
--]]

local function jointsToTable(jointsRaw)
	local joints 
	if type(jointsRaw) == "number" then
		joints = {}
		joints[1] = jointsRaw
	elseif type(jointsRaw) == "table" then
		joints = jointsRaw
	elseif type(jointsRaw) == "string" then
		joints = string.split(jointsRaw, " ")
	end
	return joints
end

-- handle nearly all about attachers and attached vehicles
local function getAttachedStatus(vehicle, element, mode, default)
	if element.dblAttacherJointIndices == nil then
		if element.attacherJointIndices ~= nil then
			element.dblAttacherJointIndices = element.attacherJointIndices
		else
			--dbgprint("getAttachedStatus: No attacherJointIndex given for DashboardLive attacher command "..tostring(mode), 4)
			element.dblAttacherJointIndices = {}
		end
	end
	
	local resultValue
	local result = default or false
	local noImplement = true
	local jointExists = false
	
	local joints 
	if type(element.dblAttacherJointIndices) == "number" then
		joints = {}
		joints[1] = element.dblAttacherJointIndices
	elseif type(element.dblAttacherJointIndices) == "table" then
		joints = element.dblAttacherJointIndices
	else
		joints = string.split(element.dblAttacherJointIndices, " ")
	end
	
	local andMode = element.dblOption ~= nil and string.find(string.lower(element.dblOption), "all") ~= nil
	local orMode = element.dblOption ~= nil and string.find(string.lower(element.dblOption), "any") ~= nil
	local firstRun = true
	
	local t = element.dblTrailer
    if t ~= nil then 
    	t = t - 1
    	if t < 0 then t = 0 end
    end
	
    for _, jointIndex in ipairs(joints) do
    	dbgprint("jointIndex: "..tostring(tonumber(jointIndex)), 4)
    	local implement
    	if tonumber(jointIndex) == 0 then
    		implement = {}
    		implement.object = vehicle
    	elseif jointIndex == "S" then
    		implement = {}
    		implement.object = vehicle:getSelectedVehicle()
    	else
    		implement = vehicle:getImplementFromAttacherJointIndex(tonumber(jointIndex)) 
    	end
    	jointExists = vehicle:getAttacherJointByJointDescIndex(tonumber(jointIndex)) ~= nil
    	dbgprint("mode: "..tostring(mode).." / jointExists: "..tostring(jointExists).." / implement: "..tostring(implement), 4)
    	--dbgprint_r(implement, 4, 1)
    	
    	if implement ~= nil then
    		-- detect and skip dolly or hookLiftTrailer
    		if t ~= nil then
				if implement.object ~= nil and
					(
						implement.object.typeName == "dolly"
					or	implement.object.typeName == "hookLiftTrailer"
					) 
				then
					t = t + 1
				end
			end
			    		
    		if mode == "hasspec" then
				resultValue = false
				local options = element.dblOption
				local option = string.split(options, " ")
				for _, c in ipairs(option) do
					local spec = findSpecialization(implement.object, c, t)
					resultValue = resultValue or spec ~= nil
				end
				dbgprint(implement.object:getFullName().." hasSpec "..tostring(options)..": "..tostring(resultValue), 4)
				
			elseif mode == "hastypedesc" then
				resultValue = false
				local _, vehicle = findSpecialization(implement.object, "spec_attachable", t)
				local options = element.dblOption
				if vehicle ~= nil and options ~= nil then
					local option = string.split(options, " ")
					for _, c in ipairs(option) do
						local typeDesc = vehicle.typeDesc or ""
						local typeDescI18n = g_i18n.texts["typeDesc_"..c]
						resultValue = resultValue or typeDesc == typeDescI18n
					end
				end
				dbgprint(implement.object:getFullName().." hasTypeDesc "..tostring(options)..": "..tostring(resultValue), 4)
				
            elseif mode == "lifted" then
            	resultValue = not recursiveCheck(implement, "getIsLowered", true, false, t)
            	dbgprint(implement.object:getFullName().." lifted: "..tostring(resultValue), 4)
            	
            elseif mode == "lowered" then
            	resultValue = recursiveCheck(implement, "getIsLowered", true, false, t)
            	dbgprint(implement.object:getFullName().." lowered: "..tostring(resultValue), 4)
            	
            elseif mode == "lowerable" then
				resultValue = recursiveCheck(implement, "getAllowsLowering", true, false, t)
				dbgprint(implement.object:getFullName().." lowerable: "..tostring(resultValue), 4)
				
			elseif mode == "lowering" or mode == "lifting" then
				if vehicle.spec_attacherJoints ~= nil and vehicle.spec_attacherJoints.attacherJoints ~= nil then
					local joint = vehicle.spec_attacherJoints.attacherJoints[tonumber(jointIndex)]
					
					local loweringRange = true
					local spec = findSpecialization(implement.object, "spec_foldable", t)
					if spec ~= nil and spec.foldMiddleAnimTime ~= nil and (spec.foldAnimTime <= (spec.turnOnFoldMinLimit or 0) or spec.foldAnimTime >= (spec.turnOnFoldMaxLimit or 1)) then 
            			loweringRange = false
            		end
					
					if mode == "lowering" then 
						resultValue = joint ~= nil and joint.isMoving and joint.moveDown and loweringRange
					else
						resultValue = joint ~= nil and joint.isMoving and not joint.moveDown and loweringRange
					end
				else
					resultValue = false
				end
			
			elseif mode == "pto" then
				resultValue = findPTOStatus(implement.object)
				
			elseif mode == "ptorpm" and vehicle.spec_motorized ~= nil and vehicle.spec_motorized.motor ~= nil then
				if findPTOStatus(implement.object) then
						resultValue = vehicle.spec_motorized.motor:getLastModulatedMotorRpm()
				else
					resultValue = 0
				end
				
            elseif mode == "foldable" then
            	local foldable = recursiveCheck(implement, getIsFoldable, t == nil, false, t) --isFoldable(implement, true)
				resultValue = foldable or false
				dbgprint(implement.object:getFullName().." foldable: "..tostring(resultValue), 4)
				
			elseif mode == "folded" then
				local foldable, foldableImplement = recursiveCheck(implement, getIsFoldable, t == nil, true, t) --isFoldable(implement, true, true, t)
				--local implement = subImplement or implement
				if foldableImplement ~= nil then
					resultValue = foldable and foldableImplement.object.getIsUnfolded ~= nil and not foldableImplement.object:getIsUnfolded() and (foldableImplement.object.spec_foldable.foldAnimTime == 1 or foldableImplement.object.spec_foldable.foldAnimTime == 0) or false
					dbgprint(implement.object:getFullName().." folded: "..tostring(resultValue), 4)
            	else
					resultValue = false
				end

            elseif mode == "unfolded" then
            	local foldable, foldableImplement = recursiveCheck(implement, getIsFoldable, t == nil, true, t) --isFoldable(implement, true, true, t)
            	if foldableImplement ~= nil then
					resultValue = foldable and foldableImplement.object.getIsUnfolded ~= nil and foldableImplement.object:getIsUnfolded() or false
            		dbgprint(implement.object:getFullName().." unfolded: "..tostring(resultValue), 4)
				else
					resultValue = false
				end

            elseif mode == "unfolding" or mode == "folding" then
            	local foldable, foldableImplement = recursiveCheck(implement, getIsFoldable, t == nil, true, t) --isFoldable(implement, true, true, t)
            	if not foldable then 
            		resultValue = false
            	else
					local spec = foldableImplement ~= nil and foldableImplement.object ~= nil and foldableImplement.object.spec_foldable or nil
					local unfolded = foldableImplement ~= nil and foldableImplement.object ~= nil and foldableImplement.object.getIsUnfolded ~= nil and foldableImplement.object:getIsUnfolded()
					if mode == "folding" then
						resultValue = spec ~= nil and not unfolded and spec.foldMoveDirection == 1 and spec.foldAnimTime > 0 and spec.foldAnimTime < 1
					else
						resultValue = spec ~= nil and not unfolded and spec.foldMoveDirection == -1 and spec.foldAnimTime > 0 and spec.foldAnimTime < 1
					end
					dbgprint(implement.object:getFullName().." "..mode..": "..tostring(resultValue), 4)
				end
				
            elseif mode == "unfoldingstate" then
            	local spec = findSpecialization(implement.object, "spec_foldable", t)
				if spec ~= nil then
					local foldable = recursiveCheck(implement, getIsFoldable, t == nil, false, t) --isFoldable(implement, true, false, t)
					if foldable and spec.foldAnimTime >= 0 and spec.foldAnimTime <= 1 then 
						resultValue = 1 - spec.foldAnimTime
					else
						resultValue = 0
					end
					dbgprint(implement.object:getFullName().." unfoldingState: "..tostring(resultValue), 4)
				end

            elseif mode == "foldingstate" then
            	local spec = findSpecialization(implement.object, "spec_foldable", t)
				if spec ~= nil then
					local foldable = recursiveCheck(implement, getIsFoldable, t == nil, false, t) --isFoldable(implement, true, false, t)
					if foldable and spec.foldAnimTime >= 0 and spec.foldAnimTime <= 1 then 
						resultValue = spec.foldAnimTime
					else
						resultValue = 0
					end
					dbgprint(implement.object:getFullName().." foldingState: "..tostring(resultValue), 4)
				end

            elseif mode == "tipping" then
            	local specTR = findSpecialization(implement.object, "spec_trailer", t)
            	resultValue = specTR ~= nil and specTR:getTipState() > 0
            	
            elseif mode == "tippingstate" then
            	local _, specImplement = findSpecialization(implement.object, "spec_trailer", t)

            	if specImplement ~= nil and specImplement.spec_trailer:getTipState() > 0 then
            		local specTR = specImplement.spec_trailer
            		local tipSide = specTR.tipSides[specTR.currentTipSideIndex]
            		resultValue = tipSide ~= nil and specImplement:getAnimationTime(tipSide.animation.name) or 0
            	else
            		resultValue = 0
            	end
            	dbgprint(implement.object:getFullName().." tippingState (trailer "..tostring(t).."): "..tostring(resultValue), 4)
            	
			elseif mode == "tipside" or mode == "tipsidetext" then
				local s = element.dblStateText or element.dblState
				local specTR = findSpecialization(implement.object, "spec_trailer", t)     
				if specTR ~= nil then
					local trailerTipSide = specTR.preferedTipSideIndex or 0
					local trailerTipSideName = specTR.tipSides ~= nil and specTR.tipSides[trailerTipSide] ~= nil and specTR.tipSides[trailerTipSide].name or " "    	
					if mode == "tipside" and s ~= nil then 
						local fullState = "info_tipSide"..tostring(s)
						local fullStateName = g_i18n.texts[fullState]
						resultValue = fullStateName == trailerTipSideName
						dbgprint("tipSide found for trailer: "..tostring(t).." / tipSide: "..tostring(fullStateName), 4) 
					elseif mode == "tipsidetext" then
						local len = string.len(element.textMask or "00.0")
						local alignment = element.textAlignment or RenderText.ALIGN_RIGHT
						resultValue = trim(trailerTipSideName, len, alignment)
						dbgprint("tipSideText found for trailer: "..tostring(t).." / tipSide: "..tostring(resultValue), 4) 
					end
				else 
					dbgprint(tostring(mode).." not found for trailer: "..tostring(t), 4)
					if mode == "tipsidetext" then
						resultValue = ""
					else
						resultValue = false
					end
				end
            
            elseif mode == "ridgemarker" then
            	local specRM = findSpecialization(implement.object, "spec_ridgeMarker")
            	resultValue = specRM ~= nil and specRM.ridgeMarkerState or 0
            
            elseif mode == "filllevel" then
            	local o, p = lower(element.dblOption), element.dblPartition
				local maxValue, pctValue, absValue, maxKGValue,absKGValue, pctKGValue
				local fillLevel = getFillLevelTable(implement.object, t, p)
				--dbgprint_r(fillLevel, 4, 2)
				
				if fillLevel.abs == nil then 
					maxValue, absValue, pctValue, absKGValue = 0, 0, 0, 0
				else
					maxValue, absValue, pctValue, absKGValue = fillLevel.max, fillLevel.abs, fillLevel.pct, fillLevel.absKg
				end
				if fillLevel.maxKg == math.huge then -- in case the trailer does not define a fill limit
					pctKGValue, maxKGValue = 0, 0
				else
					pctKGValue, maxKGValue = fillLevel.pctKg, fillLevel.maxKg
				end
				
				if o == "percent" then
					element.valueFactor = 100
					resultValue = pctValue
				elseif o == "max" then
					--element.valueFactor = 1
					resultValue = maxValue
				elseif o == "abskg" then
					resultValue = absKGValue
				elseif o == "percentkg" then
					element.valueFactor = 100
					resultValue = pctKGValue
				elseif o == "maxkg" then
					resultValue = maxKGValue
				else
					--element.valueFactor = 1
					resultValue = absValue
				end
				
			elseif mode == "balesize" or mode == "isroundbale" then
				local specBaler = findSpecialization(implement.object,"spec_baler")
				local options = lower(element.dblOption)
				if options == nil then options = "selected" end
				resultValue = default
				local baleTypeDef  
				if specBaler ~= nil and specBaler.currentBaleTypeIndex ~= nil and options == "current" then
					baleTypeDef = specBaler.baleTypes[specBaler.currentBaleTypeIndex]
				elseif specBaler ~= nil and specBaler.preSelectedBaleTypeIndex ~= nil and options == "selected" then
					baleTypeDef = specBaler.baleTypes[specBaler.preSelectedBaleTypeIndex]
				end
				if baleTypeDef ~= nil then
					if mode == "isroundbale" then 
						dbgprint("DBL isRoundBale: " .. tostring(baleTypeDef.isRoundBale),4)
						resultValue = baleTypeDef.isRoundBale
					elseif baleTypeDef.isRoundBale then
						dbgprint("DBL baleSize roundBale: " .. tostring(baleTypeDef.diameter) .. "("..options..")",4)
						resultValue = baleTypeDef.diameter * 100
					else
						dbgprint("DBL baleSize squareBale: " .. tostring(baleTypeDef.length) .. "("..options..")",4)
						resultValue = baleTypeDef.length * 100
					end
				end
			elseif mode == "balecountanz" or mode == "balecounttotal" then
				local specBaleCounter = findSpecialization(implement.object,"spec_baleCounter")	
				resultValue = default or 0
				if specBaleCounter ~= nil then 
					if mode == "balecountanz" then
						resultValue = specBaleCounter.sessionCounter
						dbgprint(implement.object:getFullName().." baleCountAnz: "..tostring(resultValue), 4)	
					else
						resultValue = specBaleCounter.lifetimeCounter
						dbgprint(implement.object:getFullName().." baleCountTotal: "..tostring(resultValue), 4)
					end
				end

			elseif mode == "wrappedbalecountanz" or mode == "wrappedbalecounttotal" then
				local specBaleCounter = findSpecialization(implement.object,"spec_wrappedBaleCounter")	
				resultValue = default or 0
				if specBaleCounter ~= nil then 
					if mode == "wrappedbalecountanz" then
						resultValue = specBaleCounter.sessionCounter or 0
						dbgprint(implement.object:getFullName().." wrappedBaleCountAnz: "..tostring(resultValue), 4)	
					else
						resultValue = specBaleCounter.lifetimeCounter or 0
						dbgprint(implement.object:getFullName().." wrappedBaleCountTotal: "..tostring(resultValue), 4)
					end
				end

			elseif mode == "locksteeringaxle" then --lockSteeringAxles by Ifko|nator, www.lsfarming-mods.com
				local c = element.dblCommand
				local specLSA = findSpecialization(implement.object, "spec_lockSteeringAxles", t)
				if specLSA ~= nil and c == "found" then
					resultValue = specLSA.foundSteeringAxle
				elseif specLSA ~= nil and c == "locked" then
					resultValue = specLSA.lockSteeringAxle
				else
					resultValue = false
				end
				dbgprint(implement.object:getFullName().." : lockSteeringAxles ("..tostring(c).."), trailer "..tostring(t)..": "..tostring(resultValue), 4)
			
			-- animation
			elseif mode == "animation" then
				local animName = element.dblCommand or "none"
				resultValue = (implement.object ~= nil and implement.object.getAnimationTime ~= nil and implement.object:getAnimationTime(animName) or 0) * element.dblFactor
				
			-- frontloader
			elseif mode == "toolrotation" or mode=="istoolrotation" then
				local factor = element.dblFactor or 1
				local specCyl = findSpecialization(implement.object, "spec_cylindered", t)
				local s = element.dblStateText or element.dblState
				dbgprint(implement.object:getFullName().." : frontLoader - " .. mode .. " - " .. s,3)
				resultValue = 0
				if specCyl ~= nil then
					for toolIndex, tool in ipairs(specCyl.movingTools) do
						if toolIndex == tonumber(element.dblOption) then
							local origin = tool.rotMax or 0
							local originDeg = math.deg(origin) * -1
							local rot = math.deg(tool.curRot[tool.rotationAxis]) * factor * -1 -- - originDeg
							if s=="origin" then rot = rot - originDeg end
							if element.dblCommand == "toolrotation" then
								resultValue = rot
							elseif element.dblCommand == "istoolrotation" then
								if element.dblMin ~= nil and element.dblMax ~= nil then
									resultValue = rot >= element.dblMin and rot <=element.dblMax
								else
									print("Warning: valueType=\"base\" cmd=\"isToolRotation\": Missing value for min or max")
									resultValue = false
								end
							end
						end
					end
				end
			elseif mode == "tooltranslation" or mode=="istooltranslation" then
				local factor = element.dblFactor or 1
				local specCyl = findSpecialization(implement.object, "spec_cylindered",t)
				local s = element.dblStateText or element.dblState
				dbgprint(implement.object:getFullName().." : frontLoader - " .. mode .. " - " .. s,3)
				resultValue = 0
				if specCyl ~= nil then
					for toolIndex, tool in ipairs(specCyl.movingTools) do
						if toolIndex == tonumber(element.dblOption) then
							--local origin = tool.transMax or 0
							local trans = tool.curTrans[tool.translationAxis] * factor
							if element.dblCommand == "tooltranslation" then
								resultValue = trans
							elseif element.dblCommand == "istooltranslation" then
								if element.dblMin ~= nil and element.dblMax ~= nil then
									resultValue = trans >= element.dblMin and trans <=element.dblMax
								else
									print("Warning: valueType=\"base\" cmd=\"istooltranslation\": Missing value for min or max")
									resultValue = false
								end
							end
						end
					end
				end
	
			elseif mode=="swathstate" then
				local specWM =  findSpecialization(implement.object, "spec_workMode",t)
				local states
				local s = element.dblStateText or element.dblState
				if type(s) == "number" then
					states = {}
					states[1] = s
				elseif type(s) == "table" then
					states = s
				else
					states = string.split(s, " ")
				end
				resultValue = false
				for _, state in ipairs(states) do
					if tonumber(state) ~= nil and specWM ~= nil then
						resultValue = resultValue or specWM.state == tonumber(state)
					end
				end
			elseif mode=="mpconditioner" then
				resultValue = false
				local specMPConverter = findSpecialization(implement.object, "spec_mower",t)
				if specMPConverter ~= nil and specMPConverter.currentConverter ~= nil then
					resultValue = specMPConverter.currentConverter == "MOWERCONDITIONER"
				end
			elseif mode=="seedtype" then
				resultValue = ""
				local specS = findSpecialization(implement.object, "spec_sowingMachine")
				if specS ~= nil then
					local fillType = g_fruitTypeManager:getFillTypeByFruitTypeIndex(specS.seeds[specS.currentSeed])
					local len = string.len(element.textMask or "xxxx")
					local alignment = element.textAlignment
					resultValue = trim(fillType.title, len, alignment)
				end
				
			elseif mode == "coveropen" then
				local coverSpec = findSpecialization(implement.object, "spec_cover", t)
				resultValue = coverSpec ~= nil and coverSpec.state > 0 or false
			
            elseif mode == "connected" then
            	resultValue = true
            	if tonumber(t) ~= nil and t > 0 then
            		if implement.object ~= nil and implement.object.spec_attacherJoints ~= nil then
            			if implement.object.spec_attacherJoints.attachedImplements ~= nil and #implement.object.spec_attacherJoints.attachedImplements < 1 then
            				resultValue = false
            			end
            		end
            		dbgprint("AttacherJoint #"..tostring(jointIndex).."(trailer = "..tostring(t+1)..") connected: "..tostring(resultValue), 4)
            	end
              	dbgprint("AttacherJoint #"..tostring(jointIndex).." connected: "..tostring(resultValue), 4)
            	
            elseif mode == "disconnected" then
            	dbgprint("AttacherJoint #"..tostring(jointIndex).." not disconnected", 4)
            	noImplement = false
            end
            
            if andMode and not firstRun then
            	result = resultValue and result
            elseif orMode then
            	result = resultValue or result
            else 
            	result = resultValue
            	firstRun = false
            end
        end
        dbgprint("result / noImplement: "..tostring(result).." / "..tostring(noImplement), 4)
    end
    if mode == "disconnected" then
        dbgprint("Disconnected!", 4)
        return noImplement and jointExists
    end
    dbgprint("returnValue: "..tostring(result), 4)
    return result
end

---- Add schema definitions to registerDashboardXMLPath function 
--function DashboardLive.addDarkModeToRegisterDashboardXMLPaths(schema, basePath, availableValueTypes)
--	print("addDarkModeToRegisterDashboardXMLPaths: basePath = "..tostring(basePath))
--	dbgprint("addDarkModeToRegisterDashboardXMLPaths : registerDashboardXMLPaths appended to "..basePath, 2)
--	schema:register(XMLValueType.STRING, basePath .. ".dashboard(?)#baseColorDarkMode", "Base color for dark mode")
--	schema:register(XMLValueType.STRING, basePath .. ".dashboard(?)#emitColorDarkMode", "Emit color for dark mode")
--	schema:register(XMLValueType.FLOAT, basePath .. ".dashboard(?)#intensityDarkMode", "Intensity for dark mode")
--	schema:register(XMLValueType.STRING, basePath .. ".dashboard(?)#textColorDarkMode", "Text color for dark mode")
--	schema:register(XMLValueType.STRING, basePath .. ".dashboard(?)#hiddenColorDarkMode", "Hidden color for dark mode")
--	schema:register(XMLValueType.STRING, basePath .. ".dashboard(?)#numberColorDarkMode", "Number color for dark mode")
--end
--Dashboard.registerDashboardXMLPaths = Utils.appendedFunction(Dashboard.registerDashboardXMLPaths, DashboardLive.addDarkModeToRegisterDashboardXMLPaths)

function DashboardLive.registerDashboardXMLPaths(schema, superfunc, basePath, availableValueTypes)
	dbgprint("registerDashboardXMLPaths : registerDashboardXMLPaths added to "..basePath, 2)
	
	local rounds = 1
	if string.sub(basePath, 1, 18) == "dashboardCompounds" then
		rounds = 2
	end
	
	local path = basePath
	for i=1,rounds do
		if i == 2 then path = path ..".dashboardLive" end
		superfunc(schema, path, availableValueTypes)
		schema:register(XMLValueType.STRING, path .. ".dashboard(?)#baseColorDarkMode", "Base color for dark mode")
		schema:register(XMLValueType.STRING, path .. ".dashboard(?)#emitColorDarkMode", "Emit color for dark mode")
		schema:register(XMLValueType.FLOAT, path .. ".dashboard(?)#intensityDarkMode", "Intensity for dark mode")
		schema:register(XMLValueType.STRING, path .. ".dashboard(?)#textColorDarkMode", "Text color for dark mode")
		schema:register(XMLValueType.STRING, path .. ".dashboard(?)#hiddenColorDarkMode", "Hidden color for dark mode")
		schema:register(XMLValueType.STRING, path .. ".dashboard(?)#numberColorDarkMode", "Number color for dark mode")
	end
end
Dashboard.registerDashboardXMLPaths = Utils.overwrittenFunction(Dashboard.registerDashboardXMLPaths, DashboardLive.registerDashboardXMLPaths)

-- Overwritten function loadEmitterDashboardFromXML to enable dark mode setting
function DashboardLive.addDarkModeToLoadEmitterDashboardFromXML(self, superfunc, xmlFile, key, dashboard, ...)
	local returnValue = superfunc(self, xmlFile, key, dashboard, ...)
	local specDBL = self.spec_DashboardLive

	-- Back up light mode values
	dashboard.baseColorLM = dashboard.baseColor
	dashboard.emitColorLM = dashboard.emitColor
	dashboard.intensityLM = dashboard.intensity
	-- Read dark mode values
	dashboard.baseColorDM = Dashboard.getDashboardColor(xmlFile, xmlFile:getValue(key .. "#baseColorDarkMode"))
	dashboard.emitColorDM = Dashboard.getDashboardColor(xmlFile, xmlFile:getValue(key .. "#emitColorDarkMode"))
	dashboard.intensityDM = xmlFile:getValue(key .. "#intensityDarkMode")

	if dashboard.baseColorDM ~= nil or dashboard.emitColorDM ~= nil or dashboard.intensityDM ~= nil then
		dbgprint("loadEmitterDashboardFromXML : Setting dark mode for "..self:getName(), 2)
		dbgprint("loadEmitterDashboardFromXML : key = "..tostring(key), 2)
		dbgprint("loadEmitterDashboardFromXML : dashboard = "..tostring(dashboard), 2)
		specDBL.darkModeExists = "true"
	end	
	return returnValue
end
Dashboard.TYPE_DATA[Dashboard.TYPES.EMITTER].loadFunc = Utils.overwrittenFunction(Dashboard.TYPE_DATA[Dashboard.TYPES.EMITTER].loadFunc, DashboardLive.addDarkModeToLoadEmitterDashboardFromXML)

-- Overwritten function loadTextDashboardFromXML to enable dark mode setting
function DashboardLive:addDarkModeToLoadTextDashboardFromXML(superfunc, xmlFile, key, dashboard, ...)
	local returnValue = superfunc(self, xmlFile, key, dashboard, ...)
	local spec = self.spec_DashboardLive

	-- solve mod conflict with realdashboard mod
	if string.find(key, "vehicle.realDashboard.dashboards") == nil then
	
		-- Back up light mode values
		dashboard.textColorLM = dashboard.textColor
		dashboard.hiddenColorDM = dashboard.hiddenColor
		-- Read dark mode values
		dashboard.textColorDM = Dashboard.getDashboardColor(xmlFile, xmlFile:getValue(key .. "#textColorDarkMode"))
		dashboard.hiddenColorDM = Dashboard.getDashboardColor(xmlFile, xmlFile:getValue(key .. "#hiddenColorDarkMode"))
	
		if dashboard.textColorDM ~= nil or dashboard.hiddenColorDM ~= nil then
			dbgprint("loadTextDashboardFromXML : Setting dark mode for "..self:getName(), 2)
			spec.darkModeExists = "true"
		end
	end
	
	return returnValue
end
Dashboard.TYPE_DATA[Dashboard.TYPES.TEXT].loadFunc = Utils.overwrittenFunction(Dashboard.TYPE_DATA[Dashboard.TYPES.TEXT].loadFunc, DashboardLive.addDarkModeToLoadTextDashboardFromXML)

-- Overwritten function loadNumberDashboardFromXML to enable dark mode setting
function DashboardLive:addDarkModeToLoadNumberDashboardFromXML(superfunc, xmlFile, key, dashboard, ...)
	local returnValue = superfunc(self, xmlFile, key, dashboard, ...)
	local spec = self.spec_DashboardLive
	
	-- Back up light mode values
	dashboard.numberColorLM = dashboard.numberColor
	-- Read dark mode values
	dashboard.numberColorDM = Dashboard.getDashboardColor(xmlFile, xmlFile:getValue(key .. "#numberColorDarkMode"))
	
	if dashboard.numberColorDM ~= nil then
		dbgprint("loadNumberDashboardFromXML : Setting dark mode for "..self:getName(), 2)
		spec.darkModeExists = "true"
	end
	
	return returnValue
end
Dashboard.TYPE_DATA[Dashboard.TYPES.NUMBER].loadFunc = Utils.overwrittenFunction(Dashboard.TYPE_DATA[Dashboard.TYPES.NUMBER].loadFunc, DashboardLive.addDarkModeToLoadNumberDashboardFromXML)

-- Prepended function defaultEmitterDashboardStateFunc to enable dark mode
function DashboardLive:addDarkModeToDefaultEmitterDashboardStateFunc(dashboard, newValue, minValue, maxValue, isActive)
	local spec = self.spec_DashboardLive
	if spec ~= nil and spec.darkMode ~= spec.darkModeLast then
		if spec.darkMode then
			dbgprint("switching to dark mode: "..tostring(self:getName()), 2)
			if dashboard.baseColorDM ~= nil then dashboard.baseColor = dashboard.baseColorDM end
			if dashboard.emitColorDM ~= nil then dashboard.emitColor = dashboard.emitColorDM end
			if dashboard.intensityDM ~= nil then dashboard.intensity = dashboard.intensityDM end
		else	
			dbgprint("switching to light mode: "..tostring(self:getName()), 2)
			if dashboard.baseColorLM ~= nil then dashboard.baseColor = dashboard.baseColorLM end
			if dashboard.emitColorLM ~= nil then dashboard.emitColor = dashboard.emitColorLM end
			if dashboard.intensityLM ~= nil then dashboard.intensity = dashboard.intensityLM end
		end
		local intensity = dashboard.intensity or 1
		if dashboard.baseColor ~= nil then 
			setShaderParameter(dashboard.node, "baseColor", dashboard.baseColor[1], dashboard.baseColor[2], dashboard.baseColor[3], intensity, false)
		end
		if dashboard.emitColor ~= nil then
			setShaderParameter(dashboard.node, "emitColor", dashboard.emitColor[1], dashboard.emitColor[2], dashboard.emitColor[3], intensity, false)
		end
	end
end
Dashboard.TYPE_DATA[Dashboard.TYPES.EMITTER].updateFunc = Utils.prependedFunction(Dashboard.TYPE_DATA[Dashboard.TYPES.EMITTER].updateFunc, DashboardLive.addDarkModeToDefaultEmitterDashboardStateFunc)

-- Prepended function defaultTextDashboardStateFunc to enable dark mode
function DashboardLive:addDarkModeToDefaultTextDashboardStateFunc(dashboard, newValue, minValue, maxValue, isActive)
	local spec = self.spec_DashboardLive
	if spec ~= nil and spec.darkMode ~= spec.darkModeLast then
		if spec.darkMode then
			dbgprint("switching to dark mode: "..tostring(self:getName()), 2)
			if dashboard.textColorDM ~= nil then dashboard.textColor = dashboard.textColorDM end
			if dashboard.hiddenColorDM ~= nil then dashboard.hiddenColor = dashboard.hiddenColorDM end
		else	
			dbgprint("switching to light mode: "..tostring(self:getName()), 2)
			if dashboard.textColorLM ~= nil then dashboard.textColor = dashboard.textColorLM end
			if dashboard.hiddenColorLM ~= nil then dashboard.hiddenColor = dashboard.hiddenColorLM end
		end
		if dashboard.textColor ~= nil then
			dashboard.characterLine:setColor(dashboard.textColor, dashboard.hiddenColor, dashboard.emissiveScale)
		end
	end
end
Dashboard.TYPE_DATA[Dashboard.TYPES.TEXT].updateFunc = Utils.prependedFunction(Dashboard.TYPE_DATA[Dashboard.TYPES.TEXT].updateFunc, DashboardLive.addDarkModeToDefaultTextDashboardStateFunc)

-- Prepended function defaultNumberDashboardStateFunc to enable dark mode
function DashboardLive:addDarkModeToDefaultNumberDashboardStateFunc(dashboard, newValue, minValue, maxValue, isActive)
	local spec = self.spec_DashboardLive
	if spec ~= nil and spec.darkMode ~= spec.darkModeLast then
		if spec.darkMode then
			dbgprint("defaultNumberDashboardStateFunc : switching to dark mode: "..tostring(self:getName()), 2)
			if dashboard.numberColorDM ~= nil then dashboard.numberColor = dashboard.numberColorDM end
		else	
			dbgprint("defaultNumberDashboardStateFunc : switching to light mode: "..tostring(self:getName()), 2)
			if dashboard.numberColorLM ~= nil then dashboard.numberColor = dashboard.numberColorLM end
		end
		if dashboard.numberColor ~= nil then
			for _, numberNode in pairs(dashboard.numberNodes) do
				dashboard.fontMaterial:setFontCharacterColor(numberNode, dashboard.numberColor[1], dashboard.numberColor[2], dashboard.numberColor[3], 1, dashboard.emissiveScale)
            end
        end
	end
end
Dashboard.TYPE_DATA[Dashboard.TYPES.NUMBER].updateFunc = Utils.prependedFunction(Dashboard.TYPE_DATA[Dashboard.TYPES.NUMBER].updateFunc, DashboardLive.addDarkModeToDefaultNumberDashboardStateFunc)

-- displayType="AUDIO"
function DashboardLive.initAudioDashboardSchema(...)
	-- already set by initSpecialization
end

function DashboardLive:loadAudioDashboardFromXML(xmlFile, key, dashboard)
	dbgprint("Audio: loadAudioDashboardFromXML", 2)
    dashboard.dblAudioFile = xmlFile:getValue(key .. "#audioFile")
    if dashboard.dblAudioFile == nil then
    	Logging.xmlError(self.xmlFile, "Audio Dashboard without soundFile!")
    	return false
    end
    dbgprint("loadAudioDashboardFromXML : audioFile: "..tostring(dashboard.dblAudioFile), 2)
    
	dashboard.dblAudioName = xmlFile:getValue(key .. "#audioName")
    if dashboard.dblAudioName == nil then
    	Logging.xmlError(self.xmlFile, "Audio Dashboard without unique audio name!")
    	return false
    end
    dbgprint("loadAudioDashboardFromXML : audioName: "..tostring(dashboard.dblAudioName), 2)
    
    local baseDirectory = self.baseDirectory
    if baseDirectory == "" then -- vanilla has no audios, so switch to DBL_VV-Path
    	baseDirectory = DashboardLive.INT_PATH or ""
    	dbgprint("loadAudioDashboardFromXML : set baseDirectory to "..tostring(DashboardLive.INT_PATH), 2)
    end
    
    local audioFile = Utils.getFilename(dashboard.dblAudioFile, baseDirectory)
    if audioFile == nil or not fileExists(audioFile) then
    	audioFile = Utils.getFilename(dashboard.dblAudioFile, DashboardLive.INT_PATH)
    end
    if audioFile == nil or not fileExists(audioFile) then
    	Logging.xmlWarning(self.xmlFile, "Audio file not found for audio dashboard "..tostring(dashboard.dblAudioName).."!")
    	return false
    end
    
    dashboard.dblAudioOutside = xmlFile:getValue(key .. "#outside") or false
    dashboard.dblAudioDistance = xmlFile:getValue(key .. "#distance") or 5.0
    
    dashboard.dblAudioSample = createSample(dashboard.dblAudioName)
	loadSample(dashboard.dblAudioSample, audioFile, false)
	dbgprint("loadAudioDashboardFromXML : sample loaded: id="..tostring(dashboard.dblAudioSample), 2)
    	
    dashboard.dblAudioLoop = xmlFile:getValue(key .. "#loop", 1)
    dbgprint("loadAudioDashboardFromXML : loop: "..tostring(dashboard.dblAudioLoop), 2)
    
    dashboard.dblAudioVolume = xmlFile:getValue(key .. "#volume", 1)
    dbgprint("loadAudioDashboardFromXML : volume: "..tostring(dashboard.dblAudioVolume), 2)
    
    return true
end

function DashboardLive.defaultAudioStateFunc(self, dashboard, newValue, minValue, maxValue, isActive)
	dbgprint("defaultAudioStateFunc : newValue = "..tostring(newValue), 4)
	dbgprint("defaultAudioStateFunc : isActive = "..tostring(isActive), 4)
	
	if type(newValue) == "number" then
        newValue = newValue > 0.5 and true or false
    end
	if newValue == nil then
        newValue = isActive
    else
        newValue = newValue and isActive
    end
    
    if self == g_currentMission.hud.controlledVehicle then
		if newValue and not dashboard.played and not isSamplePlaying(dashboard.dblAudioSample) then
			dashboard.played = true
			playSample(dashboard.dblAudioSample, dashboard.dblAudioLoop, dashboard.dblAudioVolume, 0, 0, 0)
		end
		if not newValue then
			stopSample(dashboard.dblAudioSample, 0, 0)
			dashboard.played = false
		end
	elseif dashboard.dblAudioOutside then
		if newValue and not dashboard.played and g_localPlayer ~= nil and not isSamplePlaying(dashboard.dblAudioSample) then
			local playerX, _, playerZ = localToWorld(g_localPlayer.capsuleController.rootNode, 0, 0, 0)
			--local playerX = g_currentMission.player.baseInformation.lastPositionX
			--local playerZ = g_currentMission.player.baseInformation.lastPositionZ
			local vehicleX, _, vehicleZ = localToWorld(self.rootNode, 0, 0, 0)
			local distance = math.sqrt((playerX-vehicleX)^2 + (playerZ-vehicleZ)^2)
			if distance < dashboard.dblAudioDistance then
				local volume = dashboard.dblAudioVolume * (1 - distance / dashboard.dblAudioDistance)
				dashboard.played = true
				playSample(dashboard.dblAudioSample, dashboard.dblAudioLoop, volume, 0, 0, 0)
			end
		end
		if not newValue then
			stopSample(dashboard.dblAudioSample, 0, 0)
			dashboard.played = false
		end
	end
end
Dashboard.registerDisplayType(Dashboard.TYPES.AUDIO, false, DashboardLive.initAudioDashboardSchema, DashboardLive.loadAudioDashboardFromXML, DashboardLive.defaultAudioStateFunc)

function DashboardLive.applyFontFix()
	local fontsTable = g_materialManager.fontMaterialsByName
	local fontsToFix = {"GENERIC", "GENERIC_BOLD"}
	for _, fontToFix in pairs(fontsToFix) do
		local characters = fontsTable[fontToFix].characters
		for _, char in pairs(characters) do
			if char.value == "i" then char.spacingX = 0.800 end
			if char.value == "l" then char.spacingX = 0.800 end
		end
	end
	Logging.info("DashboardLive: Font fix applied")
end

-- identify joints with mapping options
local function jointMapping(vehicle, jointIndices, jointSide, jointType)
	dbgprint("jointMapping : jointSide = "..tostring(jointSide).." / jointType = "..tostring(jointType), 2)
	dbgprint("jointMapping : jointIndices before: "..tostring(jointIndices), 2)
	local jointSpec = vehicle.spec_attacherJoints
	local sideOk
	local typeOk
	
	if jointSpec ~= nil and (jointSide ~= nil or jointType ~= nil) then
		for index, attacherJoint in pairs(jointSpec.attacherJoints) do
			sideOk = nil
			typeOk = nil
			if jointSide ~= nil then
				local wx, wy, wz = getWorldTranslation(attacherJoint.jointTransform)
				local _, _, lz = worldToLocal(vehicle.steeringAxleNode, wx, wy, wz)
				sideOk = (lz > 0 and string.lower(jointSide) == "front") or (lz < 0 and string.lower(jointSide) == "back")
			end
			
			if jointType ~= nil then
				typeOk = attacherJoint.jointType == AttacherJoints.jointTypeNameToInt[string.lower(jointType)]
			end
			
			if (sideOk == nil or sideOk == true) and (typeOk == nil or typeOk == true) then				
				if jointIndices == nil then 
					jointIndices = tostring(index)
				elseif type(jointIndices) == "table" then 
					table.insert(jointIndices, index)
				else
					jointIndices = jointIndices.." "..tostring(index)
				end
			end
		end
	end
	dbgprint("jointMapping : jointIndices after: "..tostring(jointIndices), 2)
	if type(jointIndices) == "table" then
		--dbgprint_r(jointIndices, 2, 1)
	end
	return jointIndices
end

-- GROUPS

function DashboardLive:loadDashboardGroupFromXML(superFunc, xmlFile, key, group)	
    dbgprint("loadDashboardGroupFromXML : "..self:getName()..": key: "..tostring(key), 2)
    dbgprint("loadDashboardGroupFromXML : filename: "..tostring(xmlFile.filename), 2)

	if string.sub(key, 1, 18) ~= "dashboardCompounds" then
--  *******
		dbgprint("loadDashboardGroupFromXML : superFunc...", 2)
		if not superFunc(self, xmlFile, key, group) then
			dbgprint("loadDashboardGroupFromXML : superfunc failed for group "..tostring(group.name), 2)
			return false
		end
--	*******
	end
	
    dbgprint("loadDashboardGroupFromXML : overwritten part...", 2)
    if group.name == nil then
    	group.name = xmlFile:getValue(key .. "#name")
    end
    
    group.dblCommand = lower(xmlFile:getValue(key .. "#dbl"))
    if group.dblCommand ~= nil then
		dbgprint("loadDashboardGroupFromXML : dblCommand: "..tostring(group.dblCommand), 2)
		
		if group.dblCommand == "page" then
			group.dblPage = xmlFile:getValue(key .. "#page")
			group.dblPageGroup = xmlFile:getValue(key .. "#group") or 1
			dbgprint("loadDashboardGroupFromXML : group: "..tostring(group.dblPageGroup).." / page: "..tostring(group.dblPage), 2)
		end
		
		if group.dblCommand == "darkmode" then
			local spec = self.spec_DashboardLive
			if spec ~= nil then spec.darkModeExists = "true" end
		end
		
		group.dblOperator = lower(xmlFile:getValue(key .. "#op", "and"))
		dbgprint("loadDashboardGroupFromXML : dblOperator: "..tostring(group.dblOperator), 2)
		
		group.dblOption = xmlFile:getValue(key .. "#dblOption")
		dbgprint("loadDashboardGroupFromXML : dblOption: "..tostring(group.dblOption), 2)
		
		group.dblTrailer = xmlFile:getValue(key .. "#dblTrailer")
		dbgprint("loadDashboardGroupFromXML : dblTrailer: "..tostring(group.dblTrailer), 2)
		
		group.dblActiveWithoutImplement = xmlFile:getValue(key.. "#dblActiveWithoutImplement", false)
		dbgprint("loadDashboardGroupFromXML : dblActiveWithoutImplement: "..tostring(group.dblActiveWithoutImplement), 2)
		
		group.dblAttacherJointIndices = xmlFile:getValue(key .. "#dblAttacherJointIndices", nil, true)
		local jointSide = xmlFile:getValue(key .. "#dblJointSide")
		dbgprint("loadDashboardGroupFromXML : dblJointSide: "..tostring(jointSide), 2)
		local jointType = xmlFile:getValue(key .. "#dblJointType")
		dbgprint("loadDashboardGroupFromXML : dblJointType: "..tostring(jointType), 2)
		group.dblAttacherJointIndices = jointMapping(self, group.dblAttacherJointIndices, jointSide, jointType)
		dbgprint("loadDashboardGroupFromXML : dblAttacherJointIndices: "..tostring(group.dblAttacherJointIndices), 2)
		
		group.dblSelection = xmlFile:getValue(key .. "#dblSelection", nil, true)
		dbgprint("loadDashboardGroupFromXML : dblSelection: "..tostring(group.dblSelection), 2)
		
		group.dblSelectionGroup = xmlFile:getValue(key .. "#dblSelectionGroup", nil, true)
		dbgprint("loadDashboardGroupFromXML : dblSelectionGroup: "..tostring(group.dblSelectionGroup), 2)
		
		group.dblRidgeMarker = xmlFile:getValue(key .. "#dblRidgeMarker")
		dbgprint("loadDashboardGroupFromXML : dblRidgeMarker: "..tostring(group.dblRidgeMarker), 2)
	else
		dbgprint("loadDashboardGroupFromXML : no dbl command given", 2)
	end
    
    return true
end

function DashboardLive:getIsDashboardGroupActive(superFunc, group)
    local spec = self.spec_DashboardLive
    local specCS = self.spec_crabSteering
    local specWM = self.spec_workMode
    local specRM = self.spec_ridgeMarker
    
	local returnValue = false
	
	-- command given?
	if group.dblCommand == nil then 
		return superFunc(self, group)

	-- isobus not active
	elseif group.dblCommand == "noisobus" then
		returnValue = not spec.isobusActive
	
	-- isobus active
	elseif group.dblCommand == "isobus" then
		returnValue = spec.isobusActive
	
	-- page
	elseif group.dblCommand == "page" and group.dblPage ~= nil and group.dblPageGroup ~= nil then 
		if group.dblPage and type(group.dblPage) == "number" and group.dblPage > 0 then 
			returnValue = spec.pageGroups[group.dblPageGroup] ~= nil and group.dblPage == spec.pageGroups[group.dblPageGroup].actPage
		elseif group.dblPage and type(group.dblPage) == "string" then
			returnValue = spec.pageGroups[group.dblPageGroup] ~= nil and string.find(group.dblPage, tostring(spec.pageGroups[group.dblPageGroup].actPage)) ~= nil
		else
			returnValue = group.dblPageGroup == spec.actPageGroup
		end
		
	elseif group.dblCommand == "darkmode" then
		returnValue = spec.darkMode
		
	elseif group.dblCommand == "lightmode" then
		returnValue = not spec.darkMode
	
	-- vanilla game selector
	elseif group.dblCommand == "base_selector" and group.dblSelection ~= nil then
		local dblOpt = group.dblSelection
		local selectorActive = false
		if type(dblOpt) == "number" and dblOpt == -100 then
			returnValue = spec.selectorActive < 0
		elseif type(dblOpt) == "number" and dblOpt == 100 then
			returnValue = spec.selectorActive > 0
		else
			for _,selector in ipairs(dblOpt) do
				if selector == spec.selectorActive then selectorActive = true end
			end
			returnValue = selectorActive
		end
		
	-- vanilla game selector group
	elseif group.dblCommand == "base_selectorgroup" then
		local dblOpt = group.dblSelectionGroup
		local groupActive = false
		if dblOpt ~= "" then
			for _,selGroup in ipairs(dblOpt) do
				if selGroup == spec.selectorGroup then groupActive = true end
			end
		end
		returnValue = groupActive
		
	-- vanilla game implements
	elseif group.dblCommand == "base_disconnected" then
		returnValue = getAttachedStatus(self, group, "disconnected")
	
	elseif group.dblCommand == "base_connected" then
		returnValue = getAttachedStatus(self, group, "connected")
		
	elseif group.dblCommand == "base_lifted" then
		returnValue = getAttachedStatus(self, group, "lifted", group.dblActiveWithoutImplement)
		
	elseif group.dblCommand == "base_lowered" then
		returnValue = getAttachedStatus(self, group, "lowered", group.dblActiveWithoutImplement)
	
	elseif group.dblCommand == "base_lowerable" then
		returnValue = getAttachedStatus(self, group, "lowerable", group.dblActiveWithoutImplement)
	
	elseif group.dblCommand == "base_pto" then
		returnValue = getAttachedStatus(self, group, "pto", group.dblActiveWithoutImplement)
	
	elseif group.dblCommand == "base_foldable" then
		returnValue = getAttachedStatus(self, group, "foldable", group.dblActiveWithoutImplement)
	
	elseif group.dblCommand == "base_folded" then
		returnValue = getAttachedStatus(self, group, "folded", group.dblActiveWithoutImplement)	
	
	elseif group.dblCommand == "base_unfolded" then
		returnValue = getAttachedStatus(self, group, "unfolded", group.dblActiveWithoutImplement)	
		
	--ph
	elseif group.dblCommand == "base_hasspec" then
		returnValue = getAttachedStatus(self, group, "hasspec",false)
		
	elseif group.dblCommand == "base_hastypedesc" then
		returnValue = getAttachedStatus(self, group, "hastypedesc",false)

	elseif specCS ~= nil and group.dblCommand == "base_steering" then
		local dblOpt = group.dblOption
		if dblOpt == "" or tonumber(dblOpt) == nil then
			Logging.xmlDevWarning(self.xmlFile, "No steering mode number given for DashboardLive steering command")
			return false
		end
		returnValue = specCS.state == tonumber(dblOpt)

	elseif specWM ~= nil and group.dblCommand == "base_swath" then
		local dblOpt = group.dblOption
		if dblOpt == "" or tonumber(dblOpt) == nil then
			Logging.xmlDevWarning(self.xmlFile, "No work mode number given for DashboardLive swath command")
			return false
		end
		returnValue = specWM.state == tonumber(dblOpt)
		
	-- vanilla game ridgeMarker
	elseif specRM ~= nil and group.dblCommand == "base_ridgemarker" then
		returnValue = group.dblRidgeMarker == specRM.ridgeMarkerState
		
	-- VCA / EV
	elseif group.dblCommand == "vca_park" or group.dblCommand == "ev_park" then
		returnValue = (spec.modVCAFound and self:vcaGetState("handbrake"))
					or(spec.modEVFound and self.vData.is[13])
	
	elseif group.dblCommand == "vca_diff_front" or group.dblCommand == "ev_diff_front" then
		returnValue = (spec.modVCAFound and self:vcaGetState("diffLockFront"))
					or(spec.modEVFound and self.vData.is[1])
	
	elseif group.dblCommand == "vca_diff_back" or group.dblCommand == "ev_diff_back"then
		returnValue = (spec.modVCAFound and self:vcaGetState("diffLockBack"))
					or(spec.modEVFound and self.vData.is[2])
	
	elseif group.dblCommand == "vca_diff" or group.dblCommand == "ev_diff" then
		returnValue = (spec.modVCAFound and (self:vcaGetState("diffLockFront") or self:vcaGetState("diffLockBack")))
					or(spec.modEVFound and (self.vData.is[1] or self.vData.is[2]))
	
	elseif group.dblCommand == "vca_diff_awd" or group.dblCommand == "ev_diff_awd" then
		returnValue = (spec.modVCAFound and self:vcaGetState("diffLockAWD"))
					or(spec.modEVFound and self.vData.is[3]==1)
		
	elseif group.dblCommand == "vca_diff_awdf" then
		returnValue = spec.modVCAFound and self:vcaGetState("diffFrontAdv")
	
	-- VCA / keep speed
	elseif group.dblCommand == "vca_ks" then
		returnValue = spec.modVCAFound and self:vcaGetState("ksIsOn")
	
	-- Headland Management
	elseif group.dblCommand == "hlm_active_field" then
		returnValue = spec.modHLMFound and self.spec_HeadlandManagement.isOn and not self.spec_HeadlandManagement.isActive
	
	elseif group.dblCommand == "hlm_active_headland" then
		returnValue = spec.modHLMFound and self.spec_HeadlandManagement.isOn and self.spec_HeadlandManagement.isActive
	
	elseif group.dblCommand == "hlm_on" then
		returnValue = spec.modHLMFound and self.spec_HeadlandManagement.isOn
		
	-- Guidance Steering
	elseif group.dblCommand == "gps_on" then
		local gsSpec = self.spec_globalPositioningSystem
		local hlmSpec = self.spec_HeadlandManagement
		returnValue = spec.modGuidanceSteeringFound and gsSpec ~= nil and gsSpec.lastInputValues ~= nil and gsSpec.lastInputValues.guidanceIsActive
		returnValue = returnValue or (spec.modVCAFound and self:vcaGetState("snapDirection") ~= 0) 
		returnValue = returnValue or (hlmSpec ~= nil and hlmSpec.exists and hlmSpec.isOn and hlmSpec.contour ~= 0)

	elseif group.dblCommand == "gps_active" then
		local gsSpec = self.spec_globalPositioningSystem
		local hlmSpec = self.spec_HeadlandManagement
		returnValue = spec.modGuidanceSteeringFound and gsSpec ~= nil and gsSpec.lastInputValues ~= nil and gsSpec.lastInputValues.guidanceSteeringIsActive
		returnValue = returnValue or (spec.modVCAFound and self:vcaGetState("snapIsOn")) 
		returnValue = returnValue or (spec.modEVFound and self.vData.is[5])
		returnValue = returnValue or (hlmSpec ~= nil and hlmSpec.exists and hlmSpec.isOn and not hlmSpec.isActive and hlmSpec.contour ~= 0 and not hlmSpec.contourSetActive)
		
	elseif group.dblCommand == "gps_lane+" then
		local spec = self.spec_DashboardLive
		local gsSpec = self.spec_globalPositioningSystem
		returnValue = spec.modGuidanceSteeringFound and gsSpec ~= nil and gsSpec.lastInputValues ~= nil and gsSpec.lastInputValues.guidanceIsActive
		returnValue = returnValue and gsSpec.guidanceData ~= nil and gsSpec.guidanceData.currentLane ~= nil and gsSpec.guidanceData.currentLane >= 0	

	elseif group.dblCommand == "gps_lane-" then
		local spec = self.spec_DashboardLive
		local gsSpec = self.spec_globalPositioningSystem
		returnValue = spec.modGuidanceSteeringFound and gsSpec ~= nil and gsSpec.lastInputValues ~= nil and gsSpec.lastInputValues.guidanceIsActive
		returnValue = returnValue and gsSpec.guidanceData ~= nil and gsSpec.guidanceData.currentLane ~= nil and gsSpec.guidanceData.currentLane < 0	

	-- Realistic Harvesting (RHM)
	elseif group.dblCommand == "rhm_active" then
		local rhmSpec = findSpecialization(self, "spec_rhm_Combine")
		returnValue = rhmSpec ~= nil and rhmSpec.isRhmCombine == true

	elseif group.dblCommand == "rhm_inactive" then
		local rhmSpec = findSpecialization(self, "spec_rhm_Combine")
		returnValue = not (rhmSpec ~= nil and rhmSpec.isRhmCombine == true)

	elseif group.dblCommand == "rhm_overload" then
		local rhmSpec = findSpecialization(self, "spec_rhm_Combine")
		returnValue = rhmSpec ~= nil and rhmSpec.isRhmCombine == true and rhmSpec.forDBL_overload == true

	elseif group.dblCommand == "rhm_highmoisture" then
		local rhmSpec = findSpecialization(self, "spec_rhm_Combine")
		returnValue = rhmSpec ~= nil and rhmSpec.isRhmCombine == true and rhmSpec.forDBL_highMoisture == true
	end
	
    if group.dblOperator == "and" or group.dblCommand == "page" then 
    	return superFunc(self, group) and returnValue
    else
    	return superFunc(self, group) or returnValue
    end
end

-- ELEMENTS

-- Read compound entries from vanilla path and "dashboardLive.dashboard(?)", too
function DashboardLive:loadDashboardsFromXML(superfunc, xmlFile, key, dashboardValueType, components, i3dMappings, parentNode)
	local result = superfunc(self, xmlFile, key, dashboardValueType, components, i3dMappings, parentNode)
	if string.sub(key, 1, 18) == "dashboardCompounds" then
		result = result and superfunc(self, xmlFile, key..".dashboardLive", dashboardValueType, components, i3dMappings, parentNode)
	end
	return result
end
Dashboard.loadDashboardsFromXML = Utils.overwrittenFunction(Dashboard.loadDashboardsFromXML, DashboardLive.loadDashboardsFromXML)

-- readAttributes
-- page
function DashboardLive.getDBLAttributesPage(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard.dblPage = lower(xmlFile:getValue(key .. "#page"))
	dbgprint("getDBLAttributesPage : page: "..tostring(dashboard.dblPage), 2)
	
	dashboard.dblPageGroup = lower(xmlFile:getValue(key .. "#group"))
	dbgprint("getDBLAttributesPage : group: "..tostring(dashboard.dblPageGroup), 2)
	
	return true
end

-- global entries
local function getDBLGlobalAttributes(self, xmlFile, key, dashboard, calledBy)	
	dashboard.dblCommand = xmlFile:getValue(key .. "#cmd")
    dbgprint(tostring(calledBy).." : command: "..tostring(dashboard.dblCommand), 2)

	dashboard.dblKey = key
    dashboard.dblXmlFilename = xmlFile.filename

	-- min/max/factor
	local min = xmlFile:getValue(key .. "#min")
	local max = xmlFile:getValue(key .. "#max")
	local factor = xmlFile:getValue(key .. "#factor", 1)
	if min ~= nil then dashboard.dblMin = min end
    if max ~= nil then dashboard.dblMax = max end
    if factor ~= nil then dashboard.dblFactor = factor end

	-- attacher joints
	dashboard.dblAttacherJointIndices = xmlFile:getValue(key .. "#joints")
	local jointSide = xmlFile:getValue(key .. "#jointSide")
	dbgprint(tostring(calledBy).." : jointSide: "..tostring(jointSide), 2)
	local jointType = xmlFile:getValue(key .. "#jointType")
	dbgprint(tostring(calledBy).." : jointType: "..tostring(jointType), 2)
	dashboard.dblAttacherJointIndices = jointMapping(self, dashboard.dblAttacherJointIndices, jointSide, jointType)
	dbgprint(tostring(calledBy).." : joints: "..tostring(dashboard.dblAttacherJointIndices), 2)
	
	-- state
	dashboard.dblState = xmlFile:getValue(key .. "#state") -- swath state, ridgemarker state, crabsteering state...
	dbgprint(tostring(calledBy).." : state: "..tostring(dashboard.dblState), 2)
	
	dashboard.dblStateText = xmlFile:getValue(key .. "#stateText") -- tipSide
	dbgprint(tostring(calledBy).." : stateText: "..tostring(dashboard.dblStateText), 2)
	
	-- option
	dashboard.dblOption = xmlFile:getValue(key .. "#option") -- nil or 'default'
	dbgprint(tostring(calledBy).." : option: "..tostring(dashboard.dblOption), 2)
	
	-- trailer
	dashboard.dblTrailer = xmlFile:getValue(key .. "#trailer") -- trailer
	dbgprint(tostring(calledBy).." : trailer: "..tostring(dashboard.dblTrailer), 2)
	
	-- partition
	dashboard.dblPartition = xmlFile:getValue(key .. "#partition", 0) -- trailer partition
	dbgprint(tostring(calledBy).." : partition: "..tostring(dashboard.dblPartition), 2)
	
	-- save to stack
	dashboard.dblStackTarget = xmlFile:getValue(key .. "#toStack")
	
	-- stack operations
	dashboard.dblStackSource = xmlFile:getValue(key .. "#fromStack")
	if tostring(dashboard.dblStackSource) ~= "nil" then
		dashboard.dblStackOperation = xmlFile:getValue(key .. "#calculate")
	end

	-- cond / condValue
	dashboard.dblCond = xmlFile:getValue(key .. "#cond")
	dbgprint(tostring(calledBy).." : cond: "..tostring(dashboard.dblCond), 2)
	dashboard.dblCondValue = xmlFile:getValue(key .. "#condValue")
	dbgprint(tostring(calledBy).." : condValue: "..tostring(dashboard.dblCondValue), 2)
	local valueNumber = tonumber(dashboard.dblCondValue)
	if valueNumber ~= nil then
		dashboard.dblCondValue = valueNumber
	end
	
	-- debug entry: toLog
	dashboard.dblToLog = xmlFile:getValue(key .. "#toLog")
	if dashboard.dblToLog ~= nil then
		print("toLog found!")
	end
	
	return dashboard
end

-- base
function DashboardLive.getDBLAttributesBase(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesBase")
	if dashboard.dblCommand == nil then 
		dashboard.dblCommand = ""
		dbgprint("getDBLAttributesBase : cmd is empty", 2)
    	return true
    end
    
	if dashboard.dblCommand == "filllevel" and dashboard.dblOption == "percent" then
    	dashboard.dblMin = dashboard.dblMin or 0
    	dashboard.dblMax = dashboard.dblMax or 100
	end
	
	-- warnings or infos to special constellations
	if dashboard.dblCommand == "liftstate" then
		if dashboard.dblAttacherJointIndices ~= nil then 
			local joints = jointsToTable(dashboard.dblAttacherJointIndices)
			if #joints > 1 then
				Logging.xmlDevInfo(self.xmlFile, "command `liftstate` to show state of 3P-Joint should apply to only one attacherJoint at a time, please ensure that this condition is met")
			end
		else
			Logging.xmlDevInfo(self.xmlFile, "command `liftstate` without given attacherJoint")
			return false
		end
	end
	return true
end

-- load ISOBUS connect node
function DashboardLive.getDBLAttributesIsobus(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dbgprint("getDBLAttributesIsobus: ISOBUS preparations found for vehicle: "..self:getFullName(), 2)
	dbgprint("getDBLAttributesIsobus: ISOBUS preparations found with key: "..key, 2)
	local spec = self.spec_DashboardLive
	local node = dashboard.node
	
	if spec.isobusNodes == nil then spec.isobusNodes = {} end
	local nodeAnz = #spec.isobusNodes
	spec.isobusNodes[nodeAnz + 1] = node
	dbgprint("getDBLAttributesIsobus: ISOBUS hub nodes found:", 2)
	dbgprint_r(spec.isobusNodes, 2, 2)
end

-- minimap
function DashboardLive.getDBLAttributesMiniMap(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard.dblCommand = lower(xmlFile:getValue(key .. "#cmd")) or "map"
	dashboard.scale = xmlFile:getValue(key .. "#scale") or DashboardLive.SCALE
	dashboard.node = xmlFile:getValue(key .. "#node", nil, components, i3dMappings, true)
	dbgprint("getDBLAttributesMiniMap: node = "..tostring(dashboard.node).." / command = "..tostring(dashboard.dblCommand).." / scale = "..tostring(dashboard.scale), 2)

	local mapTexture = g_currentMission.mapImageFilename
	local mapName = g_currentMission.missionInfo.map.title
	local customMap = DashboardLive.MODSETTINGSDIR..mapName
	local customMapFile = customMap.."/overview.dds"
	
	createFolder(customMap)
	
	if fileExists(customMapFile) then
		dbgprint("getDBLAttributesMiniMap: Custom miniMap configuration found. Set Texture to "..customMapFile, 2)
		mapTexture = customMapFile
	end

	if dashboard.node == nil then
		Logging.xmlWarning(self.xmlFile, "Missing 'node' for dashboard '%s'", key)
		return false
	elseif dashboard.dblCommand == "map" then
		local materialId = getMaterial(dashboard.node, 0)
		materialId = setMaterialDiffuseMapFromFile(materialId, mapTexture, true, true, false)
		setMaterial(dashboard.node, materialId, 0)
		dbgprint("getDBLAttributesMiniMap: MiniMap Material set to "..tostring(materialId).." / texture set to "..mapTexture, 2)
	end

	return true
end

-- combine
function DashboardLive.getDBLAttributesCombine(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
    dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesCombine")
	if dashboard.dblCommand == nil then 
    	Logging.xmlWarning(self.xmlFile, "No '#cmd' given for valueType 'combine'")
    	return false
    end

	dashboard.dblDefault = xmlFile:getValue(key .. "#default")
	dbgprint("getDBLAttributesRHM : default: "..tostring(dashboard.dblDefault), 2)
	local isBoolean = dashboard.dblDefault == "true" or dashboard.dblDefault == "false"
	if isBoolean then
		dashboard.dblDefault = dashboard.dblDefault == "true"
	end

	local defaultValue = tonumber(dashboard.dblDefault)
	if defaultValue ~= nil then
		dashboard.dblDefault = defaultValue
	end

	return true
end

-- rda
function DashboardLive.getDBLAttributesRDA(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesRDA")
	dashboard.dblCommand = lower(xmlFile:getValue(key .. "#cmd"))
    if dashboard.dblCommand == nil then 
    	Logging.xmlWarning(self.xmlFile, "No '#cmd' given for valueType 'rda'")
    	return false
    end
	return true
end

-- vca
function DashboardLive.getDBLAttributesVCA(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesVCA")
    if dashboard.dblCommand == nil then 
    	Logging.xmlWarning(self.xmlFile, "No '#cmd' given for valueType 'vca'")
    	return false
    end
	return true
end

-- extendedCruiseControl / speedControl
function DashboardLive.getDBLAttributesCC(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesCC")
	if dashboard.dblCommand == nil then 
    	Logging.xmlWarning(self.xmlFile, "No '#cmd' given for valueType 'cc'")
    	return false
    end
	return true
end

-- Headland Management
function DashboardLive.getDBLAttributesHLM(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesHLM")
	if dashboard.dblCommand == nil then dashboard.dblCommand = "" end
	return true
end

-- gps
function DashboardLive.getDBLAttributesGPS(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesGPS")
	return true
end

function DashboardLive.getDBLAttributesGPSNumbers(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesGPSNumbers")
	return true
end

-- ps
function DashboardLive.getDBLAttributesPS(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesPS")
	return true
end

-- selector
function DashboardLive.getDBLAttributesSelection(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard.dblSelection = xmlFile:getValue(key .. "#selection", nil, true)
	dbgprint("getDBLAttributesSelection : selection: "..tostring(dashboard.dblSelection), 2)
	
	dashboard.dblSelectionGroup = xmlFile:getValue(key .. "#selectionGroup", nil, true)
	dbgprint("getDBLAttributesSelection : selectionGroup: "..tostring(dashboard.dblSelectionGroup), 2)
	
	if dashboard.dblSelection == nil and dashboard.dblSelectionGroup == nil then 
		Logging.xmlWarning(self.xmlFile, "Neither '#selection' nor '#selectionGroup' given for valueType 'selector'")
		return false
	end
	if dashboard.dblSelection ~= nil and dashboard.dblSelectionGroup ~= nil then 
		Logging.xmlWarning(self.xmlFile, "'#selection' and '#selectionGroup' given for valueType 'selector'")
		return false
	end
	
	return true
end

-- baler
function DashboardLive.getDBLAttributesBaler(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesBaler")
	dashboard.dblOption = lower(xmlFile:getValue(key .. "#option", "selected")) -- 'selected' or 'current'
	return true
end

-- lock steering axles
function DashboardLive.getDBLAttributesLSA(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesLSA")	
	return true
end

-- combineXP by yumi
function DashboardLive.getDBLAttributesCXP(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesCXP")	
	return true
end

-- print
function DashboardLive.getDBLAttributesPrint(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesPrint")	
	dashboard.dblOption = dashboard.dblOption or ""
	dbgprint("getDBLAttributePrint : option: "..tostring(dashboard.dblOption), 1)
	return true
end

-- frontLoader
function DashboardLive.getDBLAttributesFrontloader(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesFrontloader")
	dashboard.dblCommand = lower(xmlFile:getValue(key .. "#cmd", "toolrotation")) -- rotation,  minmax
    dbgprint("getDBLAttributesFrontloader : command: "..tostring(dashboard.dblCommand), 2)
	dashboard.dblOption = xmlFile:getValue(key .. "#option", "1") -- number of tool
	dashboard.dblStateText = xmlFile:getValue(key .. "#stateText","origin")
	dashboard.dblState = xmlFile:getValue(key .. "#state","origin")
	return true
end

-- movingTool
function DashboardLive.getDBLAttributesMovingTool(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesMovingTool")
	dashboard.dblOption = xmlFile:getValue(key .. "#option", "1") -- number of tool
	dashboard.dblFactor = xmlFile:getValue(key .. "#factor", "1") -- factor
	dashboard.dblStateText = xmlFile:getValue(key .. "#stateText","origin")
	dashboard.dblState = xmlFile:getValue(key .. "#state","origin")
	return true
end

-- animation
function DashboardLive.getDBLAttributesAnimation(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesAnimation")
	return true
end

-- precisionFarming
function DashboardLive.getDBLAttributesPrecisionFarming(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesPrecisionFarming")
	return true
end

-- CVTaddon
function DashboardLive.getDBLAttributesCVT(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesCVT")
	dashboard.dblDefault = xmlFile:getValue(key .. "#default")
	dbgprint("getDBLAttributesCVT : default: "..tostring(dashboard.dblDefault), 2)	
	local isBoolean = dashboard.dblDefault == "true" or dashboard.dblDefault == "false"
	if isBoolean then
		dashboard.dblDefault = dashboard.dblDefault == "true"
	end
	
	local defaultValue = tonumber(dashboard.dblDefault)
	if defaultValue ~= nil then
		dashboard.dblDefault = defaultValue
	end
	
	return true
end

-- Realistic Damage System
function DashboardLive.getDBLAttributesRDS(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesRDS")	
	dashboard.dblDefault = xmlFile:getValue(key .. "#default")
	dbgprint("getDBLAttributesRDS : default: "..tostring(dashboard.dblDefault), 2)
		
	return true
end

-- realGPS
function DashboardLive.getDBLAttributesRGPS(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesVCA")	
	return true
end

-- ADS
function DashboardLive.getDBLAttributesADS(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesVCA")	
	return true
end

-- Realistic Harvesting (RHM)
--[[ DEPRECATED!
function DashboardLive.getDBLAttributesRHM(self, xmlFile, key, dashboard, components, i3dMappings, parentNode)
	dashboard = getDBLGlobalAttributes(self, xmlFile, key, dashboard, "getDBLAttributesRHM")
	dashboard.dblDefault = xmlFile:getValue(key .. "#default")
	dbgprint("getDBLAttributesRHM : default: "..tostring(dashboard.dblDefault), 2)
	local isBoolean = dashboard.dblDefault == "true" or dashboard.dblDefault == "false"
	if isBoolean then
		dashboard.dblDefault = dashboard.dblDefault == "true"
	end

	local defaultValue = tonumber(dashboard.dblDefault)
	if defaultValue ~= nil then
		dashboard.dblDefault = defaultValue
	end

	return true
end
--]]

-- check returned dashboard values to avoid mismatch
function DashboardLive:getValue(superfunc, dashboard)
	local value, min, max, center, isNumber = superfunc(self, dashboard)
	local displayType = dashboard.displayTypeIndex
	
	local function getDisplayType(index)
		for displayType, displayTypeIndex in pairs(Dashboard.TYPES) do
			if displayTypeIndex == index then
				return displayType
			end
		end
		return "unknown"
	end
	
	local function errorHandling(expected, value, dashboard)
		if dashboard.errorHandlingDone == nil or (dashboard.dblToLog ~= nil and dashboard.logPrintDone == nil) then
			local printToLog
			if expected ~= "" then
				Logging.devWarning("Type mismatch: "..tostring(expected).." expected but "..type(value).. " found!")
				printToLog = Logging.devWarning
				printToLog("*** value = "..tostring(value))
			else
				Logging.info("DashboardLive DEBUG printToLog: returned value ("..type(value)..") is "..tostring(value))
				printToLog = Logging.info
			end
			printToLog("*** xmlFilename = "..tostring(dashboard.dblXmlFilename))
			printToLog("*** xmlKey = "..tostring(dashboard.dblKey))
			printToLog("*** displayType = "..tostring(getDisplayType(dashboard.displayTypeIndex)))
			printToLog("*** valueType = "..tostring(dashboard.valueType.fullName))
			printToLog("*** cmd = "..tostring(dashboard.dblCommand))
			printToLog("*** option = "..tostring(dashboard.dblOption))
			printToLog("*** state = "..tostring(dashboard.dblState))
			printToLog("*** trailer = "..tostring(dashboard.dblTrailer))
			printToLog("*** partition = "..tostring(dashboard.dblPartition))
			printToLog("*** cond = "..tostring(dashboard.dblCond))
			printToLog("*** condValue = "..tostring(dashboard.dblCondValue))		
			printToLog("================")
			dbgprintCallstack(2)
			dashboard.errorHandlingDone = true
			if dashboard.dblToLog == "once" then dashboard.logPrintDone = true end
		end
	end
	
	local printToLog = dashboard.dblToLog ~= nil
	
	if displayType == Dashboard.TYPES.EMITTER then
		if type(value) ~= "boolean" and type(value) ~= "number" then
			errorHandling("boolean or number", value, dashboard)
			value = false
		end
	elseif displayType == Dashboard.TYPES.NUMBER then
		if type(value) ~= "number" and type(value) ~= "string" then
			errorHandling("number or String", value, dashboard)
			value = 0
		end
	elseif displayType == Dashboard.TYPES.ANIMATION then
		if type(value) ~= "boolean" and type(value) ~= "number" then
			errorHandling("boolean or number", value, dashboard)
			value = 0
		end
	elseif displayType == Dashboard.TYPES.ROT then
		if type(value) ~= "boolean" and type(value) ~= "number" then
			errorHandling("boolean or number", value, dashboard)
			value = 0
		end
	elseif displayType == Dashboard.TYPES.TRANS then
		if type(value) ~= "boolean" and type(value) ~= "number" then
			errorHandling("boolean or number", value, dashboard)
			value = 0
		end
	elseif displayType == Dashboard.TYPES.VISIBILITY then
		if type(value) ~= "boolean" and type(value) ~= "number" then
			errorHandling("boolean or number", value, dashboard)
			value = false
		end
	elseif displayType == Dashboard.TYPES.TEXT then
		if type(value) ~= "string" and type(value) ~= "number" then
			errorHandling("string or number", value, dashboard)
			value = ""
		end
	elseif displayType == Dashboard.TYPES.SLIDER then
		if type(value) ~= "boolean" and type(value) ~= "number" then
			errorHandling("boolean or number", value, dashboard)
			value = 0
		end
	elseif displayType == Dashboard.TYPES.MULTI_STATE then
		if type(value) ~= "table" and type(value) ~= "number" and type(value) ~= "string" and type(value) ~= "boolean" then
			errorHandling("boolean, table, number or string", value, dashboard)
			value = 0
		end
	end
	
	if printToLog then
		errorHandling("", value, dashboard)
	end
	
	return value, min, max, center, isNumber
end
DashboardValueType.getValue = Utils.overwrittenFunction(DashboardValueType.getValue, DashboardLive.getValue)

function DashboardLive:getDefaultValue(dashboard)
	local displayType = dashboard.displayTypeIndex
	local returnValue = dashboard.dblDefault
	if returnValue == nil then
		if displayType == Dashboard.TYPES.EMITTER then
			if dashboard.minActiveValue ~= nil or dashboard.maxActiveValue ~= nil then
				returnValue = 0
			else
				returnValue = false
			end
		elseif displayType == Dashboard.TYPES.NUMBER then
			returnValue = 0
		elseif displayType == Dashboard.TYPES.ANIMATION then
			returnValue = 0
		elseif displayType == Dashboard.TYPES.ROT then
			returnValue = 0
		elseif displayType == Dashboard.TYPES.TRANS then
			returnValue = 0
		elseif displayType == Dashboard.TYPES.VISIBILITY then
			if dashboard.minActiveValue ~= nil or dashboard.maxActiveValue ~= nil then
				returnValue = 0
			else
				returnValue = false
			end
		elseif displayType == Dashboard.TYPES.TEXT then
			returnValue = ""
		elseif displayType == Dashboard.TYPES.SLIDER then
			returnValue = 0
		elseif displayType == Dashboard.TYPES.MULTI_STATE then
			returnValue = 0
		elseif displayType == Dashboard.TYPES.AUDIO then
			returnValue = false
		end
	end
	return returnValue
end

-- conditions
local function calculate(returnValue, stack, dashboard)
	local cond = dashboard.dblCond
	local condValue = dashboard.dblCondValue
	
	if type(returnValue) == "number" and type(stack) == "table" then
		local value = stack[tostring(dashboard.dblStackSource)]
		if value ~= nil then
			local op = dashboard.dblStackOperation
			if op == "add" then
				returnValue = returnValue + (tonumber(value) or 0)
			elseif op == "sub1" then
				returnValue = returnValue - (tonumber(value) or 0)
			elseif op == "sub2" then
				returnValue = (tonumber(value) or 0) - returnValue
			elseif op == "mul" then
				returnValue = returnValue * (tonumber(value) or 1)
			elseif op == "div1" then
				returnValue = returnValue / (tonumber(value) or 1)
			elseif op == "div2" then
				local quotient = returnValue ~= 0 and returnValue or 1
				returnValue = (tonumber(value) or 0) / quotient
			end
		end
	end
	
	if dashboard.dblFactor ~= nil and type(returnValue) == "number" then
		returnValue = returnValue * dashboard.dblFactor
	end
	if dashboard.dblMin ~= nil and type(returnValue) == "number" then
		returnValue = math.max(returnValue, dashboard.dblMin)
	end
	if dashboard.dblMax ~= nil and type(returnValue) == "number" then
		returnValue = math.min(returnValue, dashboard.dblMax)
	end
	
	if cond ~= nil then
		if type(returnValue) == "boolean" and (cond == "not" or cond == "notequal") then
			returnValue = not returnValue
		end
		
		if type(returnValue) == "number" and condValue ~= nil and type(condValue) == "number" then
			if cond == "less" then
				returnValue = (returnValue < condValue)
			elseif cond == "lessequal" then
				returnValue = (returnValue <= condValue)
			elseif cond == "more" then
				returnValue = (returnValue > condValue)
			elseif cond == "moreequal" then
				returnValue = (returnValue >= condValue)
			elseif cond == "equal" then
				returnValue = (returnValue == condValue)
			elseif cond == "notequal" then
				returnValue = (returnValue ~= condValue)
			end
		end

		if type(returnValue) == "string" and condValue ~= nil and type(condValue) == "string" then
			if cond == "equal" then
				dbgprint("checkCondition: returnValue = "..tostring(returnValue), 4)
				returnValue = string.lower(returnValue) == string.lower(condValue)
			elseif cond == "notequal" then
				dbgprint("checkCondition: returnValue = "..tostring(returnValue), 4)
				returnValue = string.lower(returnValue) ~= string.lower(condValue)
			elseif cond == "contains" then
				dbgprint("checkCondition: returnValue = "..tostring(returnValue), 4)
				returnValue = string.find(string.lower(returnValue), string.lower(condValue)) ~= nil
			end
		end
	end
	
	if dashboard.dblStackTarget ~= nil then
		stack[tostring(dashboard.dblStackTarget)] = returnValue
	end
	
	dbgprint("calculate: resulting returnValue = "..tostring(returnValue), 4)
	return returnValue
end

-- get states
function DashboardLive.getDashboardLivePage(self, dashboard)
	dbgprint("getDashboardLivePage : dblPage: "..tostring(dashboard.dblPage)..", dblPageGroup: "..tostring(dashboard.dblPageGroup), 4)
	local spec = self.spec_DashboardLive
	local groupNum = tonumber(dashboard.dblPageGroup)
	local pageNum = tonumber(dashboard.dblPage)
	local returnValue = false
	
	if groupNum ~= nil and pageNum == nil then
		returnValue = groupNum == spec.actPageGroup
	elseif pageNum ~= nil then
		groupNum = groupNum or 1 -- it makes no sense without given group, but maybe there aren't any groups so let set it to 1 in his case
		returnValue = pageNum == spec.pageGroups[groupNum].actPage
	end
	
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveBase(self, dashboard)
	dbgprint("getDashboardLiveBase : dblCommand: "..tostring(dashboard.dblCommand), 4)
	if dashboard.dblCommand ~= nil then
		local specMO = self.spec_motorized
		local specCS = self.spec_crabSteering
		local specPI = self.spec_pipe
		local specAJ = self.spec_attacherJoints
		local cmds   = lower(dashboard.dblCommand)
		local j, s, o = dashboard.dblAttacherJointIndices, dashboard.dblStateText or dashboard.dblState, dashboard.dblOption
		local cmd = string.split(cmds, " ")
		local returnValue = false
		
		for _, c in ipairs(cmd) do
			-- joint states
			if c == "disconnected" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "disconnected")
			
			elseif c == "connected" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "connected")
	
			elseif c == "lifted" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "lifted", o == "default")
				
			elseif c == "lifting" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "lifting")
				
			elseif c == "lowering" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "lowering")
	
			elseif c == "lowered" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "lowered", o == "default")

			elseif c == "lowerable" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "lowerable", o == "default")

			elseif c == "pto" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "pto", o == "default")

			elseif c == "foldable" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "foldable", o == "default")

			elseif c == "folded" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "folded", o == "default")

			elseif c == "unfolded" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "unfolded", o == "default")
			
			elseif c == "folding" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "folding")
			
			elseif c == "unfolding" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "unfolding")
			
			elseif c == "tipping" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "tipping", o == "default")
				
			elseif c == "swath" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "swathstate", o == "default")
				
			elseif c == "mpconditioner" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "mpconditioner", o == "default")
				
			elseif c == "coveropen" then
				returnValue = returnValue or getAttachedStatus(self, dashboard, "coveropen")
			end
		end
		
		-- player name
		if cmds == "playername" then
			local len = string.len(dashboard.textMask or "xxxx")
			local alignment = dashboard.textAlignment or "LEFT"
	
			returnValue = trim(g_currentMission.playerNickname, len, alignment)
		end
		
		-- seedType
		if cmds == "seedtype" then
				returnValue = getAttachedStatus(self, dashboard, "seedtype", "")
		end
		
		-- ptoRpm
		if cmds == "ptorpm" then
			if not dashboard.dblFactor then dashboard.dblFactor = 0.625 end
			returnValue = getAttachedStatus(self, dashboard, "ptorpm", 0)
		end
		
		-- cultivator state
		if cmds == "cultivator" then 
			local spec = findSpecialization(self, "spec_cultivator") 
			if spec ~= nil then
				if s == "deepmode" then
					returnValue = spec.isSubsoiler and spec.useDeepMode
				elseif s == "normalmode" then
					returnValue = not spec.isSubsoiler and spec.useDeepMode
				elseif s == "shallowmode" then
					returnValue = not spec.isSubsoiler and not spec.useDeepMode
				end
			end
		end
		
		-- crabSteering
		if cmds == "crabsteering" and specCS ~= nil then
			local dblState = dashboard.dblState
			if dblState ~= nil and tonumber(dblState) ~= nil then
				returnValue = specCS.state == tonumber(dblState)
			else
				Logging.xmlDevWarning(self.xmlFile, "No steering mode number given for DashboardLive crabSteering command")
			end
		end
		
		-- fillLevel	
		if cmds == "filllevel" then
			returnValue = getAttachedStatus(self, dashboard, "filllevel", 0)
			
		-- fillLevel of overload target
		elseif cmds == "targetfilllevel" then
			local spec = self.spec_DashboardLive
			local function getValue(option, target, fillUnit)
				if option == "abs" then
					return math.floor(fillUnit.fillLevel)
				elseif option == "max" then
					return math.floor(fillUnit.capacity)
				elseif option == "percent" then
					local akt = math.floor(fillUnit.fillLevel)
					local max = math.floor(fillUnit.capacity)
					return max ~= 0 and math.floor((akt/max)*100)/100 or 0
				elseif option == "name" then
					local len = dashboard.textMask ~= nil and string.len(dashboard.textMask) or 0
					local name = target.getFullName ~= nil and target:getFullName() or ""
					if string.len(name) > len then
						name = target.getName ~= nil and target:getName() or ""
					end
					return name
				elseif option == "overloading" then
					return specPI.nearestObjectInTriggers.isDischargeObject
				else
					return true
				end
			end
			
			if o == "abs" or o == "max" or o == "percent" then
				returnValue = 0
			elseif o == "name" then
				returnValue = ""
			end
			
			if specPI ~= nil then
				dbgprint("targetFillLevel: specPI exists", 4)
				local targetId = specPI.nearestObjectInTriggers.objectId
				if targetId ~= nil then
					local target = NetworkUtil.getObject(targetId)	
					if target ~= nil and target.spec_fillUnit ~= nil then
						local unit = specPI.nearestObjectInTriggers.fillUnitIndex
						local fillUnit = target.spec_fillUnit.fillUnits[unit]
						returnValue = getValue(o, target, fillUnit)
					end
				end
			elseif specAJ ~= nil then
				dbgprint("targetFillLevel: specAJ exists", 4)
				local implements = self:getRootVehicle():getChildVehicles()
				for _, implement in pairs(implements) do
					local spec_di = implement.spec_dischargeable
					if spec_di ~= nil then
						local dischargeNode = spec_di.currentDischargeNode
						if dischargeNode ~= nil then
							local target, unit = implement:getDischargeTargetObject(dischargeNode)
							if target ~= nil and target.spec_fillUnit ~= nil then
								local fillUnit = target.spec_fillUnit.fillUnits[unit]
								returnValue = getValue(o, target, fillUnit)
								break -- only one discharging process has to be found
							end
						end
					end
				end								
			end	
			if spec.targetFillLevel == nil then
				spec.targetFillLevel = {}
			end
			if type(returnValue) == "number" and o ~= nil then
				if returnValue == 0 and spec.delayTime > 0 then
					returnValue = spec.targetFillLevel[o] or 0
				elseif returnValue > 0 then
					spec.targetFillLevel[o] = returnValue
					spec.delayTime = DashboardLive.DELAYTIME
				elseif spec.delayTime == 0 and spec.targetFillLevel[o] ~= nil then
					spec.targetFillLevel[o] = nil
				end
			end	
			if type(returnValue) == "string" and o ~= nil then
				if returnValue == "" and spec.delayTime > 0 then
					returnValue = spec.targetFillLevel[o] or ""
				elseif returnValue ~= "" then
					spec.targetFillLevel[o] = returnValue
					spec.delayTime = DashboardLive.DELAYTIME
				elseif spec.delayTime == 0 and spec.targetFillLevel[o] ~= nil then
					spec.targetFillLevel[o] = nil
				end
			end
		
		-- fillType (text or icon)
		elseif cmds == "filltype" then
			dbgprint("fillType: option = "..tostring(dashboard.dblOption), 4)
			returnValue = false
			local t = dashboard.dblTrailer
			local _, device = findSpecialization(self, "spec_fillUnit", t)
			if device ~= nil then
				local o = lower(dashboard.dblOption)
				local p = dashboard.dblPartition or 1
				local fillUnit = device:getFillUnitByIndex(p)
				if fillUnit ~= nil then
					local fillTypeIndex = fillUnit.fillType
					
					if o == "name" then
						if s ~= nil and type(s) == "string" then
							local ftName = g_fillTypeManager:getFillTypeNameByIndex(fillTypeIndex)
							dbgprint("fillType: fillTypeName = "..ftName, 4)
							returnValue = ftName == s
						else
							local ftName = g_fillTypeManager:getFillTypeTitleByIndex(fillTypeIndex)
							dbgprint("fillType: fillTypeTitle = "..ftName, 4)
							returnValue = ftName
						end
						
					elseif o == "icon" then
						local ftPath = g_fillTypeManager.fillTypes[fillTypeIndex] ~= nil and g_fillTypeManager.fillTypes[fillTypeIndex].hudOverlayFilename
						dbgprint("fillType: Path is "..tostring(ftPath), 4)
						if ftPath ~= nil and ftPath ~= "" then
							if ftPath ~= dashboard.ftPath then
								local materialId = getMaterial(dashboard.node, 0)
								materialId = setMaterialDiffuseMapFromFile(materialId, ftPath, true, true, false)
								setMaterial(dashboard.node, materialId, 0)
								dashboard.ftPath = ftPath
								dbgprint("fillType: Icon texture set to "..ftPath, 4)
							end
							returnValue = true
						end
					end
				end
			end
			if returnValue == false and o == "name" and s == nil then
				returnValue = ""
			end
			
		-- hasSpec	
		elseif cmds == "hasspec" then
			returnValue = getAttachedStatus(self, dashboard, "hasspec", false)
			
		-- hasTypeDesc
		elseif cmds == "hastypedesc" then
			returnValue = getAttachedStatus(self, dashboard, "hastypedesc", false)
			
		-- tippingState
		elseif cmds == "tippingstate" then
			returnValue = getAttachedStatus(self, dashboard, "tippingstate", 0)
			
		-- ridgeMarker
		elseif cmds == "ridgemarker" then
			if s == "" or tonumber(s) == nil then
				Logging.xmlDevWarning(self.xmlFile, "No ridgeMarker state given for DashboardLive ridgeMarker command")
				returnValue = false
			end
			returnValue = getAttachedStatus(self, dashboard, "ridgemarker") == tonumber(s)
		
		-- foldingState
		elseif cmds == "foldingstate" then
			returnValue = getAttachedStatus(self, dashboard, "foldingstate", 0)
			
		elseif cmds == "unfoldingstate" then
			returnValue = getAttachedStatus(self, dashboard, "unfoldingstate", 0)
		
		-- lowering state
		elseif cmds == "liftstate" and self.spec_attacherJoints ~= nil then
			dbgprint("getDashboardLiveBase : liftstate:", 4)
			local joints = jointsToTable(j) or {}
			returnValue = 0
			for i, jointIndex in ipairs(joints) do
				local attacherJoint = self.spec_attacherJoints.attacherJoints[tonumber(jointIndex)]
				if attacherJoint ~= nil and attacherJoint.moveAlpha ~= nil then
					returnValue = math.max(returnValue, 1 - attacherJoint.moveAlpha)
					dbgprint("getDashboardLiveBase : liftstate "..tostring(i)..": "..tostring(returnValue), 4)
					dbgrender("liftstate: "..tostring(returnValue), 1+2*i, 3)
				end
			end
			
		-- tipSide / tipSideText
		elseif cmds == "tipside" or cmds == "tipsidetext" then
			returnValue = getAttachedStatus(self, dashboard, cmds, 0)
			
		-- variable workwidth
		elseif cmds == "workwidth" then 
			local specVW = findSpecialization(self, "spec_variableWorkWidth", dashboard.dblTrailer)
			if specVW ~= nil then
				local isLeft = lower(o) == "left"
				local width, _, valid = specVW:getVariableWorkWidth(isLeft)
				returnValue = valid and math.abs(width) or 1
			else
				returnValue = 1
			end
		
		-- real clock
		elseif cmds == "realclock" then
			returnValue = getDate("%T")

		-- Battery voltages
		elseif cmds == "battery" then
		    local mspec = self.spec_motorized.motor
		    local batteryVoltage = self.spec_motorized.battery or 0
			-- local op = lower(option)
			local o = dashboard.dblOption
		    local rpmFactor = 0
		    if mspec ~= nil and mspec.maxRpm and mspec.minRpm then
		        local divisor = mspec.maxRpm - mspec.minRpm
		        if divisor > 0 then
		            rpmFactor = (mspec.lastMotorRpm - mspec.minRpm) / divisor
		            rpmFactor = math.max(0, math.min(1, rpmFactor))
		        end
		    end

		    if mspec ~= nil and mspec.lastMotorRpm > (mspec.minRpm - 100) then
		        if o == "12v" then
		            batteryVoltage = (13.6 + (math.random() * 0.5)) + (rpmFactor * 0.5)
		        elseif o == "24v" then
		            batteryVoltage = (26.8 + (math.random() * 0.5)) + (rpmFactor * 1.2)
		        elseif o == "50v" then 
		            batteryVoltage = (49.8 + (math.random() * 0.4)) - (rpmFactor * 3.5)
		        elseif o == "400v" then
		            batteryVoltage = (395.0 + (math.random() * 2.5)) - (rpmFactor * 30.0)
		        elseif o == "800v" then
		            batteryVoltage = (790.0 + (math.random() * 5.0)) - (rpmFactor * 50.0)
		        end
		    else
		        if o == "12v" then
		            batteryVoltage = 12.2 + (math.random() * 0.4 - 0.2)
		        elseif o == "24v" then
		            batteryVoltage = 24.4 + (math.random() * 0.4 - 0.2)
		        elseif o == "50v" then
		            batteryVoltage = 51.2 + (math.random() * 0.4 - 0.2)
		        elseif o == "400v" then
		            batteryVoltage = 398.5 + (math.random() * 1.5 - 0.75)
		        elseif o == "800v" then
		            batteryVoltage = 797.0 + (math.random() * 3.0 - 1.5)
		        end
		    end
		    -- returnValue = batteryVoltage or 0
			returnValue = tonumber(string.format("%.1f", batteryVoltage)) or 0

		-- Hectare / hour | useful: interpolationSpeed="0.00005"
		elseif cmds == "haperhour" then
			local specGS = self.spec_globalPositioningSystem
			local speed = self:getLastSpeed() or 0
			local width = self:getAttacherToolWorkingWidth() or 0
			if specGS ~= nil and specGS.guidanceData ~= nil and specGS.guidanceData.width ~= nil then
				width = specGS.guidanceData.width or self:getAttacherToolWorkingWidth() or 0
			end
			local ha_per_hour = (speed * width) / 10
			returnValue = ha_per_hour or 0.0

		-- Liters / Hectare | useful: interpolationSpeed="0.009"
		elseif cmds == "litersperha" then
		    local specGS = self.spec_globalPositioningSystem
		    local speed = self:getLastSpeed() or 0
		    local mspec = self.spec_motorized
		    local width = self:getAttacherToolWorkingWidth() or 0
		    
		    if specGS ~= nil and specGS.guidanceData ~= nil and specGS.guidanceData.width ~= nil then
		        width = specGS.guidanceData.width or self:getAttacherToolWorkingWidth() or 0
		    end
		    local ha_per_hour = (speed * width) / 10
		    local liters_per_hour = 0
		    if mspec ~= nil and mspec.lastFuelUsage ~= nil then
		        liters_per_hour = mspec.lastFuelUsage
		    end

		    local liters_per_ha = 0.0
		    if speed > 0.9 and ha_per_hour > 0 then
		        liters_per_ha = liters_per_hour / ha_per_hour
		    else
		        liters_per_ha = 0.0
		    end
		    returnValue = liters_per_ha or 0.0

		-- heading
		elseif cmds == "heading" or cmds == "headingtext1" or cmds == "headingtext2" or cmds == "headingtext3" 
		 or cmds == "headingtext1de" or cmds == "headingtext2de" or cmds == "headingtext3de" then
			local x1, _, z1 = localToWorld(self.rootNode, 0, 0, 0)
			local x2, _, z2 = localToWorld(self.rootNode, 0, 0, 1)
			local dx, dz = x2 - x1, z2 - z1
			local heading = math.floor(180 - (180 / math.pi) * math.atan2(dx, dz))
			if cmds == "heading" then
				returnValue = heading
			elseif cmds == "headingtext2" or cmds == "headingtext2de"  then
				local headingTexts = {"N", "NE", "E", "SE", "S", "SW", "W", "NW"}
				if cmds == "headingtext2de" then
					headingTexts = {"N", "NO", "O", "SO", "S", "SW", "W", "NW"}
				end
				local index = math.floor(((heading + 22.5) % 360) * 8 / 360) + 1
				dbgprint("heading: "..tostring(heading).." / index: "..tostring(index), 4)
				returnValue = headingTexts[index]
			elseif cmds == "headingtext3" or cmds == "headingtext3de" then
                local headingTexts = {
                    "N", "NNE", "NE", "ENE",
                    "E", "ESE", "SE", "SSE",
                    "S", "SSW", "SW", "WSW",
                    "W", "WNW", "NW", "NNW"
                }
				if cmds == "headingtext3de" then
					headingTexts = {
                    "N", "NNO", "NO", "ONO",
                    "O", "OSO", "SO", "SSO",
                    "S", "SSW", "SW", "WSW",
                    "W", "WNW", "NW", "NNW"
                	}
				end
                local index = math.floor(((heading + 11.25) % 360) / 22.5) + 1
                dbgprint("heading: "..tostring(heading).." / index: "..tostring(index), 4)
                returnValue = headingTexts[index]
			else
				local headingTexts = {"N", "E", "S", "W"}
				if cmds == "headingtext1de" then
					headingTexts = {"N", "O", "S", "W"}
				end
				local index = math.floor(((heading + 45) % 360) * 4 / 360) + 1
				returnValue = headingTexts[index]
			end

		-- field number
		elseif cmds == "fieldnumber" then
			local fieldNum = 0
			local x, _, z = getWorldTranslation(self.rootNode)
			local farmland = g_farmlandManager:getFarmlandAtWorldPosition(x, z)
			if farmland ~= nil then 
				fieldNum = farmland.id 
			end
			returnValue = fieldNum
			dbgprint("fieldnumber: "..tostring(returnValue), 4)
			
		elseif cmds == "motorfan" then
			if specMO ~= nil then
				local specFan = specMO.motorFan
				if specFan ~= nil then
					returnValue = specFan.enabled
				end
			end
		elseif cmds == "radio" then
			if o == "volume" then
				returnValue = g_gameSettings:getValue("radioVolume")
			elseif o == "station" then
				local senderName = g_soundPlayer ~= nil and g_soundPlayer.currentChannelName or "Off"
				local len = string.len(dashboard.textMask or "xxxx")
				local alignment = dashboard.textAlignment or "LEFT"
				returnValue = trim(senderName, len, alignment)
			else
				returnValue = g_soundPlayer ~= nil and g_soundPlayer.isPlaying or false
			end
			
		-- empty command is allowed here to add symbols (EMITTER) in off-state, too
		elseif cmds == "" then
			returnValue = true
		end
		
		local specDBL = self.spec_DashboardLive
		return calculate(returnValue, specDBL.stack, dashboard)
	end
	
	return false
end

function DashboardLive.getDashboardLiveIsobus(self, dashboard)
	return true
end

function DashboardLive.getDashboardLiveMiniMap(self, dashboard)
	dbgprint("getDashboardLiveMiniMap : dblCommand: "..tostring(dashboard.dblCommand), 4)
	
	local spec = self.spec_DashboardLive
	if spec == nil or dashboard.node == nil then 
		print("no dashboard node for minimap given")
		return false 
	end
	
	local cmd = lower(dashboard.dblCommand)
	
	-- position
	local node = self.steeringAxleNode or self.rootNode
	local x, _, z = localToWorld(node, 0, 0, 0)
	local xf, _, zf = localToWorld(node, 0, 0, 1)
	local dx, dz = xf - x, zf - z
	local quotient = 2 * g_currentMission.mapWidth

	-- heading
	local heading = math.atan2(dx, dz) + math.pi

	if cmd == "map" then
		if self == g_currentMission.hud.controlledVehicle then
			-- zoom
			local speed = self:getLastSpeed()
			local width = g_currentMission.mapWidth
			local scale = DashboardLive.SCALE
			local zoomFactor = math.clamp(speed / 50, 0, 1)
			local zoomTarget
	
			-- zoom-in on field
			local onField = FSDensityMapUtil.getFieldDataAtWorldPosition(x, 0, z)
			if onField then 
				zoomTarget = 0.33 --* (width/2048) 
			else
				zoomTarget = 1
			end
	
			--smooth zoom
			if zoomTarget - 0.02 > spec.zoomValue then
				spec.zoomValue = spec.zoomValue + 0.02
			elseif zoomTarget + 0.02 < spec.zoomValue then
				spec.zoomValue = spec.zoomValue - 0.02
			end
			local zoom = (spec.zoomValue + 0.25 * zoomFactor) / (width/2048)
	
			--orientations
			if spec.orientation == "north" then
				heading = 0
			elseif spec.orientation == "overview" then
				heading = 0
				zoom = (2048/width)
				scale = 0.5
				--x = 0
				--z = 0
			end
	
			setShaderParameter(dashboard.node, "map", x/quotient, -z/quotient, scale * zoom, heading)
			dbgprint("getDashboardLiveMiniMap : Finished with Pos "..tostring(x/quotient)..","..tostring(z/quotient).." / scale "..tostring(scale * zoom).. " / heading "..tostring(heading), 4)
		end
		return true
		
	elseif cmd == "posmarker" then
		if self == g_currentMission.hud.controlledVehicle then
			if spec.orientation == "rotate" then 
				heading = 0
			end			
			setRotation(dashboard.node, 0, heading, 0)
			dbgprint("getDashboardLiveMiniMap : Finished with heading "..tostring(heading), 4)
		end
		return true
	end
	return false
end

function DashboardLive.getDashboardLiveCombine(self, dashboard)
	dbgprint("getDashboardLiveCombine : dblCommand: "..tostring(dashboard.dblCommand), 4)
	dbgprint("getDashboardLiveCombine : dblState: "..tostring(dashboard.dblState), 4)
	local spec = self.spec_combine
	local specDBL = self.spec_DashboardLive
	local specRHM = findSpecialization(self, "spec_rhm_Combine")
	local specXP = findSpecialization(self, "spec_xpCombine")

	local c = dashboard.dblCommand
	local s = dashboard.dblStateText or dashboard.dblState
	
	local returnValue
	
	-- realistic harvesting
	if specRHM ~= nil and c ~= nil then
		if specRHM.isRhmCombine == true and type(c) == "string" then
			local rhmValue = specRHM["forDBL_"..c] 
			if rhmValue == nil then rhmValue = specRHM["forDBL_"..lower(c)] end
			dbgprint("rhmValue = "..tostring(rhmValue), 4)
			if s ~= nil then
				if tonumber(s) ~= nil then
					returnValue = tostring(rhmValue) == tostring(s)
				else
					local states = string.split(tostring(s), " ")
					if states ~= nil and type(states) == "table" then
						for _, state in pairs(states) do
							returnValue = returnValue or (tostring(rhmValue) == tostring(state))
						end
					end
				end
			elseif rhmValue ~= nil then
				returnValue = rhmValue
			else
				returnValue = DashboardLive:getDefaultValue(dashboard)
			end
			if type(returnValue) == "number" and returnValue ~= returnValue then
				returnValue = 0
			end

		else
			local opt = lower(dashboard.dblOption)
			if opt == "fallbackmotorload" then
				returnValue = (self.getMotorLoadPercentage ~= nil and ((self:getMotorLoadPercentage() or 0) * 100))
					or (self.spec_motorized and self.spec_motorized.smoothedLoadPercentage and (self.spec_motorized.smoothedLoadPercentage * 100))
					or 0
			elseif opt == "fallbackmotorload80" then
				returnValue = ((self.getMotorLoadPercentage ~= nil and (self:getMotorLoadPercentage() or 0))
					or (self.spec_motorized and self.spec_motorized.smoothedLoadPercentage)
					or 0) * 80
			else
				returnValue = DashboardLive:getDefaultValue(dashboard)
			end
		end
	end

	-- combineXP and base only needs lower case command
	c = lower(c)

	-- combine XP
	if returnValue == nil and specXP ~= nil and c ~= nil then
		if specXP.mrCombineLimiter ~= nil then
			local mr = specXP.mrCombineLimiter
			if c == "tonperhour" then
				returnValue = mr.tonPerHour
			elseif c == "engineload" or c == "load" then
				returnValue = mr.engineLoad * mr.loadMultiplier * 100
			elseif c == "yield" then
				returnValue = mr.yield
				if returnValue ~= returnValue then
					returnValue = 0
				end
			elseif c == "highmoisture" then
				returnValue = mr.highMoisture
			end
			dbgprint("combineXP returnValue: "..tostring(mr[c]), 4)
		else
			dbgprint("combineXP returnValue ("..tostring(self:getFullName()).."): nil --> false (spec not found)", 2)
		end
	end

	-- base combine part
	if returnValue == nil and spec ~= nil and c ~= nil then		
		if c == "chopper" then
			if s == "enabled" then
				returnValue = not spec.isSwathActive
			elseif s == "active" then
				returnValue = spec.chopperPSenabled
			end
			
		elseif c == "swath" then
			if s == "enabled" then 
				returnValue = spec.isSwathActive
			elseif s == "active" then
				returnValue = spec.strawPSenabled
			end
			
		elseif c == "filling" then
			returnValue = spec.isFilling
		
		elseif c == "hectars" then
			returnValue = spec.workedHectars
			
		elseif c == "cutheight" then
			local specCutter = findSpecialization(self, "spec_cutter")
			if specCutter ~= nil then
				returnValue = specCutter.currentCutHeight or ""
			end
		
		elseif c == "pipestate" then
			local specPipe = self.spec_pipe
			if specPipe ~= nil and s ~= nil and tonumber(s) ~= nil then
				returnValue = specPipe.currentState == tonumber(s)
			end
			
		elseif c == "pipefolding" then
			local specPipe = self.spec_pipe
			if specPipe ~= nil then
				returnValue = specPipe.currentState ~= specPipe.targetState
			end
		
		elseif c == "pipefoldingstate" then
			local specPipe = self.spec_pipe
			if specPipe ~= nil then
				returnValue = specPipe:getAnimationTime(specPipe.animation.name)
				dbgprint("pipeFoldingState: "..tostring(returnValue), 4)
			end		
			
		elseif c == "overloading" then
			local spec_dis = self.spec_dischargeable
			if spec_dis ~= nil then
				if s ~= nil and tonumber(s) ~= nil then
					returnValue = spec_dis:getDischargeState() == tonumber(s)
				else
					returnValue = spec_dis:getDischargeState() > 0
				end
			end
		
		elseif c == "load" then
			local specMO = self.spec_motorized ~= nil and self.spec_motorized.motor or nil
			if specMO ~= nil then
				returnValue = specMO.smoothedLoadPercentage * 100
			end

		elseif c == "hectaresPerHour" then
			local speed = self:getLastSpeed() or 0
			local width = self:getAttacherToolWorkingWidth() or 0
			local ha_per_hour = (speed * width) / 10
			returnValue = ha_per_hour or 0.0
		end
	end

	if returnValue == nil then returnValue = false end

	return calculate(returnValue, specDBL.stack, dashboard)
end

function DashboardLive.getDashboardLiveRDA(self, dashboard)
	dbgprint("getDashboardLiveRDA : dblCommand: "..tostring(dashboard.dblCommand), 4)
	local specRDA = self.spec_tirePressure
	local specDBL = self.spec_DashboardLive
	local returnValue = false
	
	if specRDA ~= nil and dashboard.dblCommand ~= nil then
		local c = lower(dashboard.dblCommand)
		local o = dashboard.dblOption
		
		if c == "inflating" then
			returnValue = specRDA.isInflating
			
		elseif c == "pressure" then
			if o == "target" then
				returnValue = specRDA.inflationPressureTarget
			elseif o == "min" then
				returnValue = specRDA.pressureMin
			elseif o == "max" then
				returnValue = specRDA.pressureMax
			else
				returnValue = specRDA.inflationPressure
			end
			
		elseif c == "maxSpeed" then
			returnValue = specRDA.maxSpeed
		end
	elseif specRDA == nil then
		if dashboard.dblCommand == "inflating" then
			returnValue = false
		else
			returnValue = 0
		end
	end
	return calculate(returnValue, specDBL.stack, dashboard)
end

function DashboardLive.getDashboardLiveVCA(self, dashboard)
	dbgprint("getDashboardLiveVCA : dblCommand: "..tostring(dashboard.dblCommand), 4)
	
	local returnValue = false
	local spec = self.spec_DashboardLive
	
	if dashboard.dblCommand ~= nil then
		local c = lower(dashboard.dblCommand)
		
		-- VCA: VehicleControlAddon
		if spec.modVCAFound then
			dbgprint("getDashboardLiveVCA : Entering VCA section", 4)
			local specVCA = self.spec_vca
			local vcaResult
			if c == "park" then
				vcaResult = self:vcaGetState("handbrake")
			elseif c == "diff_front" then
				vcaResult = self:vcaGetState("diffLockFront")
			elseif c == "diff_back" then
				vcaResult = self:vcaGetState("diffLockBack")
			elseif c == "diff" then
				vcaResult = self:vcaGetState("diffLockFront") or self:vcaGetState("diffLockBack")
			elseif c == "diff_awd" then
				vcaResult = self:vcaGetState("diffLockAWD")
			elseif c == "diff_awdf" then
				vcaResult = self:vcaGetState("diffFrontAdv")
			elseif c == "ks" then
				vcaResult = self:vcaGetState("ksIsOn")
			elseif c == "ksvalue" then
				vcaResult = self:vcaGetState("ksIsOn") and math.floor(self:vcaGetState("keepSpeed") * 10) / 10 or 0
			elseif c == "slip" then
				vcaResult = specVCA.wheelSlip ~= nil and (specVCA.wheelSlip - 1) or 0
			elseif c == "speed2" then
				vcaResult = self:vcaGetState("ccSpeed2")
			elseif c == "speed3" then
				vcaResult = self:vcaGetState("ccSpeed3")
			end
			if type(vcaResult) == "boolean" then
				returnValue = returnValue or vcaResult
			elseif vcaResult ~= nil then
				returnValue = vcaResult
			end
			dbgprint("getDashboardLiveVCA : VCA sectionresult: "..tostring(returnValue), 4)
		end
		
		-- EV: EnhancedVehicle
		if spec.modEVFound then
			dbgprint("getDashboardLiveVCA : Entering EV section", 4)
			local evResult
			if c == "park" then
				evResult = self.vData.is[13]
			elseif c == "diff_front" then
				evResult = self.vData.is[1]
			elseif c == "diff_back" then
				evResult = self.vData.is[2]
			elseif c == "diff" then
				evResult = self.vData.is[1] or self.vData.is[2]
			elseif c == "diff_awd" then
				evResult = self.vData.is[3]==1
			elseif c == "ksvalue" then
				evResult = 0
			end
			if type(evResult) == "boolean" then
				returnValue = returnValue or evResult
			elseif evResult ~= nil then
				returnValue = evResult
			end
			dbgprint("getDashboardLiveVCA : EV sectionresult: "..tostring(returnValue), 4)
		end

		-- MVC: MoreVehicleControls 
		if spec.modMVCFound then
			dbgprint("getDashboardLiveVCA : Entering MVC section", 4)
			local mvcSpec = self.spec_moreVehicleControls
			local mvcDiffSpec = self.spec_mvcDifferentials
			local mvcResult
			if c == "park" then
				mvcResult = mvcSpec.handbrake
			elseif c == "diff_front" then
				mvcResult = mvcDiffSpec.frontDiff
			elseif c == "diff_back" then
				mvcResult = mvcDiffSpec.rearDiff
			elseif c == "diff" then
				mvcResult = mvcDiffSpec.frontDiff or mvcDiffSpec.rearDiff
			elseif c == "diff_awd" then
				mvcResult = mvcDiffSpec.driveMode == 1
			elseif c == "ks" then
				mvcResult = mvcSpec.keepSpeedActive or false
			elseif c == "ksvalue" then
				mvcResult = 0
			end
			if type(mvcResult) == "boolean" then
				returnValue = returnValue or mvcResult
			elseif mvcResult ~= nil then
				returnValue = mvcResult
			end
			dbgprint("getDashboardLiveVCA : MVC sectionresult: "..tostring(returnValue), 4)
		end

		-- DC: DriveControl
		if spec.modDCFound then
			dbgprint("getDashboardLiveVCA : Entering DC section", 4)
			local dcSpec = self.spec_driveControl
			local dcResult
			if c == "park" then
				dcResult = self:getDriveControlState(FS25_DriveControl.DriveControl.STATE_PARKING_BRAKE)
			elseif c == "diff_front" then
				dcResult = self:getDriveControlState(FS25_DriveControl.DriveControl.STATE_LOCK_FRONT)
			elseif c == "diff_back" then
				dcResult = self:getDriveControlState(FS25_DriveControl.DriveControl.STATE_LOCK_BACK)
			elseif c == "diff" then
				dcResult = self:getDriveControlState(FS25_DriveControl.DriveControl.STATE_LOCK_FRONT) or self:getDriveControlState(FS25_DriveControl.DriveControl.STATE_LOCK_BACK)
			elseif c == "diff_awd" then
				dcResult = self:getDriveControlState(FS25_DriveControl.DriveControl.STATE_LOCK_CENTER)
			elseif c == "diff_awdf" then
				dcResult = self:getDriveControlState(FS25_DriveControl.DriveControl.STATE_AWD)
			elseif c == "ks" then
				dcResult = self:getDriveControlState(FS25_DriveControl.DriveControl.STATE_KEEP_SPEED)
			elseif c == "ksvalue" then
				dcResult = dcSpec.keepSpeedTargetSent or 0
			end
			if type(dcResult) == "boolean" then
				returnValue = returnValue or dcResult
			elseif dcResult ~= nil then
				returnValue = dcResult
			end
			dbgprint("getDashboardLiveVCA : DC sectionresult: "..tostring(returnValue), 4)
		end

		-- DT: Drivetrain
		if spec.modDTFound then
			dbgprint("getDashboardLiveVCA : Entering DT section", 4)
			local dtSpec = self["spec_FS25_FD_Drivetrain.fdDrivetrain"]
			local dtResult
			if c == "park" then
				dtResult = dtSpec.fdVehicleParkBrakeState
			elseif c == "diff_front" then
				dtResult = dtSpec.frontLock
			elseif c == "diff_back" then
				dtResult = dtSpec.rearLock
			elseif c == "diff" then
				dtResult = dtSpec.frontLock or dtSpec.rearLock
			elseif c == "diff_awd" then
				dtResult = dtSpec.awd
			end
			if type(dtResult) == "boolean" then
				returnValue = returnValue or dtResult
			elseif dtResult ~= nil then
				returnValue = dtResult
			end
			dbgprint("getDashboardLiveVCA : DT sectionresult: "..tostring(returnValue), 4)
		end

		if c == "slip" then
			local slip = self.spec_wheels ~= nil and self.spec_wheels.SlipSmoothed ~= nil and self.spec_wheels.SlipSmoothed or 0
			if type(returnValue) == "number" then 
				returnValue = math.max(returnValue, slip) 
			else 
				returnValue = slip
			end
		end
	end

	dbgprint("getDashboardLiveVCA : result: "..tostring(returnValue), 4)
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveCC(self, dashboard)
	dbgprint("getDashboardLiveCC : dblCommand: "..tostring(dashboard.dblCommand).." / dblState: "..tostring(dashboard.dblState), 4)
	local spec = self.spec_DashboardLive
	local specECC = self.spec_extendedCruiseControl

	local c = lower(dashboard.dblCommand)
	local state = tonumber(dashboard.dblState)
	local returnValue = false
	
	if c == "active" then
		if specECC ~= nil then
			if state ~= nil then
				returnValue = specECC.activeSpeedGroup == state
			else 
				returnValue = specECC.activeSpeedGroup
			end	
		elseif spec.modMVCFound then
			local specMVC = self.spec_moreVehicleControls
			if state ~= nil then
				returnValue = specMVC.activePreset == state
			else
				returnValue = specMVC.activePreset
			end	
		elseif spec.modSpeedControlFound then
			local specCC = self.speedControl
			if state ~= nil then
				returnValue = specCC.currentKey == state
			else
				returnValue = specCC.currentKey
			end
		elseif self.spec_drivable ~= nil then
			local specCC = self.spec_drivable.cruiseControl
			if state ~= nil then 
				returnValue = specCC.state and state == 3
			else
				returnValue = specCC.state and 3
			end
		end
	end	
	
	if c == "speed" and state ~= nil then
		returnValue = 0
		if specECC ~= nil then
			returnValue = specECC.cruiseSpeedGroups[state].forward
		elseif spec.modMVCFound then
			local specMVC = self.spec_moreVehicleControls
			if specMVC.activePreset == 1 then
				returnValue = specMVC.ccSpeed1
			elseif specMVC.activePreset == 2 then 
				returnValue = specMVC.ccSpeed2
            else 
				returnValue = specMVC.ccSpeed3
			end
		elseif spec.modSpeedControlFound then
			local specCC = self.speedControl
			returnValue = specCC.keys[state].speed
		elseif self.spec_drivable ~= nil then
			local specCC = self.spec_drivable.cruiseControl
			returnValue = specCC.speed or ""
		end
	end
	
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveHLM(self, dashboard)
	dbgprint("getDashboardLiveHLM : dblOption: "..tostring(dashboard.dblOption), 4)
	local spec = self.spec_DashboardLive
	local specHLM = self.spec_HeadlandManagement
	
	local c = lower(dashboard.dblCommand)
	local o = dashboard.dblOption
	local returnValue = false

	if specHLM ~= nil and specHLM.exists then
	
		if c == "" or c == "mode" then
			if o == "field" then
				returnValue = specHLM.isOn and not specHLM.isActive and (specHLM.contour == 0 or specHLM.contour == nil)
			elseif o == "headland" then
				returnValue = specHLM.isOn and specHLM.isActive
			elseif o == "contour" then
				returnValue = specHLM.isOn and not specHLM.isActive and (specHLM.contour ~= 0 and specHLM.contour ~= nil)
			else
				returnValue = specHLM.isOn
				if dashboard.dblCond ~= nil and type(returnValue) == "boolean" then
					if dashboard.dblCond == "not" then
						returnValue = not returnValue
					end
				end
			end
		end
		if c == "automatic" then
			local headlandAutomatic	  = not specHLM.autoOverride and (specHLM.useHLMTriggerF or specHLM.useHLMTriggerB)
			local headlandAutomaticGS = not specHLM.autoOverride and (specHLM.modGuidanceSteeringFound and specHLM.useGuidanceSteeringTrigger) 
			local headlandAutomaticResume = specHLM.autoResume and not specHLM.autoOverride 
		
			if o == "field" then
				returnValue = specHLM.isOn and not specHLM.isActive and (headlandAutomatic or headlandAutomaticGS)
			elseif o == "headland" then
				returnValue = specHLM.isOn and specHLM.isActive and headlandAutomaticResume
			elseif o == "override" then
				returnValue = specHLM.isOn and specHLM.autoOverride
			end
		end
	end	

	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveGPS(self, dashboard)
	dbgprint("getDashboardLiveGPS : dblOption: "..tostring(dashboard.dblOption), 4)
	local spec = self.spec_DashboardLive
	local specAI = self.spec_aiAutomaticSteering
	local specGS = self.spec_globalPositioningSystem
	local o = dashboard.dblOption
	
	local returnValue = false
	
	if o == "on" then
		--returnValue = specAI ~= nil and specAI.steeringFieldCourse ~= nil
		returnValue = specAI ~= nil and self:getAIAutomaticSteeringState() > 1
		returnValue = returnValue or specGS ~= nil and specGS.lastInputValues ~= nil and specGS.lastInputValues.guidanceIsActive
		returnValue = returnValue or (spec.modVCAFound and self:vcaGetState("snapDirection") ~= 0) 
		returnValue = returnValue or (spec.modEVFound and self.vData.is[5])
		
		if dashboard.dblCond ~= nil and type(returnValue) == "boolean" then
			if dashboard.dblCond == "not" then
				returnValue = not returnValue
			end
		end
	
	elseif o == "active" then
		returnValue = specAI ~= nil and self:getAIAutomaticSteeringState() > 2
		returnValue = returnValue or (specGS ~= nil and specGS.lastInputValues ~= nil and specGS.lastInputValues.guidanceSteeringIsActive)
		returnValue = returnValue or (spec.modVCAFound and self:vcaGetState("snapIsOn")) 
		returnValue = returnValue or (spec.modEVFound and self.vData.is[5])
		
		if dashboard.dblCond ~= nil and type(returnValue) == "boolean" then
			if dashboard.dblCond == "not" then
				returnValue = not returnValue
			end
		end

	elseif o == "lane+" then
		returnValue = specGS ~= nil and specGS.lastInputValues ~= nil and specGS.lastInputValues.guidanceIsActive
		returnValue = returnValue and specGS.guidanceData ~= nil and specGS.guidanceData.currentLane ~= nil and specGS.guidanceData.currentLane >= 0	

	elseif o == "lane-" then
		returnValue = specGS ~= nil and specGS.lastInputValues ~= nil and specGS.lastInputValues.guidanceIsActive
		returnValue = returnValue and specGS.guidanceData ~= nil and specGS.guidanceData.currentLane ~= nil and specGS.guidanceData.currentLane < 0
	end	
	
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveGPSLane(self, dashboard)
	dbgprint("getDashboardLiveGPS : dblOption: "..tostring(dashboard.dblOption), 4)
	local o = string.lower(dashboard.dblOption or "")
	local spec = self.spec_DashboardLive
	local specGS = self.spec_globalPositioningSystem
	local returnValue = 0
	
	if spec.modGuidanceSteeringFound and specGS ~= nil and specGS.guidanceData ~= nil and specGS.guidanceData.currentLane ~= nil then
		returnValue = math.abs(specGS.guidanceData.currentLane)
	end
	
	if o == "delta" or o == "dir" or o == "dirleft" or o == "dirright" then
		local gsValue = specGS ~= nil 
						and specGS.guidanceData ~= nil 
						and specGS.guidanceData.alphaRad ~= nil 
						and specGS.guidanceData.snapDirectionMultiplier ~= nil 
						and math.floor(specGS.guidanceData.alphaRad * specGS.guidanceData.snapDirectionMultiplier * 100) / 100 
						or 0
		
		if o == "delta" then
			returnValue = gsValue
		end
		
		if o == "dir" and gsValue < 0 then
			returnValue = -1
		elseif o == "dir" and gsValue > 0 then
			returnValue = 1
		elseif o == "dir" then
			returnValue = 0
		end
		
		if o == "dirleft" then
			returnValue = gsValue < -0.02
		elseif o == "dirright" then
			returnValue = gsValue > 0.02
		end		
	end
	
	if o == "headingdelta" then
		local x1, _, z1 = localToWorld(self.rootNode, 0, 0, 0)
		local x2, _, z2 = localToWorld(self.rootNode, 0, 0, 1)
		local dx, dz = x2 - x1, z2 - z1
		
		local heading = math.floor(180 - (180 / math.pi) * math.atan2(dx, dz))
		local snapAngle = 0
		
		-- we need to find the snap angle, specific to the Guidance Mod used
		-- Guidance Steering
		if specGS ~= nil and specGS.lastInputValues ~= nil and specGS.lastInputValues.guidanceIsActive then
			if specGS.guidanceData ~= nil and specGS.guidanceData.snapDirection ~= nil then
				local lineDirX, lineDirZ = unpack(specGS.guidanceData.snapDirection)
				snapAngle = -math.deg(math.atan(lineDirX/lineDirZ))
			end
		-- VCA
		elseif (spec.modVCAFound and self:vcaGetState("snapDirection") ~= 0)  then
			local curSnapAngle, _, _ = self:vcaGetCurrentSnapAngle( math.atan2(dx, dz) )
			snapAngle = 180 - math.deg(curSnapAngle)
		end

		local offset = heading - snapAngle
		if offset > 180 then 
			offset = offset - 360
		end
		if offset > 90 then
			offset = offset - 180
		end
		if offset < -90 then
			offset = offset + 180
		end
		returnValue = offset
	end
	
	if dashboard.dblMin ~= nil and type(returnValue) == "number" then
		returnValue = math.max(returnValue, dashboard.dblMin)
	end
	if dashboard.dblMax ~= nil and type(returnValue) == "number" then
		returnValue = math.min(returnValue, dashboard.dblMax)
	end
	
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveGPSWidth(self, dashboard)
	dbgprint("getDashboardLiveGPSWidth : dblOption: "..tostring(dashboard.dblOption), 4)
	local spec = self.spec_DashboardLive
	local specAI = self.spec_aiAutomaticSteering
	local specGS = self.spec_globalPositioningSystem
	local o = lower(dashboard.dblOption)
	local returnValue = 0
	
	if spec.modGuidanceSteeringFound and specGS ~= nil and specGS.guidanceData ~= nil and specGS.guidanceData.width ~= nil then
		returnValue = specGS.guidanceData.width
	end
	if spec.modVCAFound and self:vcaGetState("snapDirection") ~= 0 then 
		returnValue = self.spec_vca.snapDistance
	end
	if specAI ~= nil and returnValue == 0 then
		if o ~= "workwidth" and specAI.steeringFieldCourse ~= nil and specAI.steeringFieldCourse.fieldCourseSettings ~= nil then
			returnValue = specAI.steeringFieldCourse.fieldCourseSettings.implementWidth
		else
			returnValue = self:getAttacherToolWorkingWidth()
		end
	end
	dbgprint("getDashboardLiveGPSWidth : returnValue: "..tostring(returnValue), 4)
	return calculate(returnValue, spec.stack, dashboard)
end
		
function DashboardLive.getDashboardLivePS(self, dashboard)
	dbgprint("getDashboardLivePS : running", 4)
	local o, s = dashboard.dblOption, dashboard.dblState
	local spec = self.spec_DashboardLive
	local specPS = findSpecialization(self, "spec_proSeedTramLines")
	local specSE = findSpecialization(self, "spec_proSeedSowingExtension")
	local returnValue = " "
	
	if specPS ~= nil and specSE ~= nil then
		if o == "mode" then
			if tonumber(s) ~= nil then
				returnValue = specPS.tramLineMode == tonumber(s)
			elseif FS22_proSeed ~= nil and FS22_proSeed.ProSeedTramLines ~= nil then
				local mode = specPS.tramLineMode
				local text = FS22_proSeed.ProSeedTramLines.TRAMLINE_MODE_TO_KEY[mode]
				local len = string.len(dashboard.textMask or "xxxx")
				returnValue = trim(g_i18n.modEnvironments["FS22_proSeed"]:getText(("info_mode_%s"):format(text)), len)
			end
		elseif o == "distance" then
			returnValue = specPS.tramLineDistance
		elseif o == "lanedrive" then
			returnValue = specPS.currentLane
		elseif o == "lanefull" then
			local maxLine = specPS.tramLinePeriodicSequence
			if maxLine == 2 and specPS.tramLineDistanceMultiplier == 1 then maxLine = 1 end
			returnValue = maxLine
		elseif o == "tram" then
			returnValue = specPS.createTramLines
		elseif o == "fert" then
			returnValue = specSE.allowFertilizer
		elseif o == "areawork" then
			returnValue = specSE.sessionHectares
		elseif o == "areafield" then
			returnValue = specSE.totalHectares
		elseif o == "timeuse" then
			returnValue = specSE.hectarePerHour
		elseif o == "seeduse" then
			returnValue = specSE.seedUsage
		elseif o == "segment" then
			local state = tonumber(s) or 0
			returnValue = specPS.shutoffMode == state
		elseif o == "tramtype" then
			returnValue = specPS.createPreMarkedTramLines
		elseif o == "audio" then
			returnValue = specSE.allowSound
		end	
	elseif o == "tram" or o == "fert" or o == "segment" or o == "tramtype" or o == "audio" then
		returnValue = false
	end
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveSelection(self, dashboard)
	dbgprint("getDashboardLiveSelection : dblSelection, dblSelectionGroup: "..tostring(dashboard.dblSelection)..", "..tostring(dashboard.dblSelectionGroup), 4)

	local spec = self.spec_DashboardLive
	local s, g = dashboard.dblSelection, dashboard.dblSelectionGroup
	
-- vanilla game selector
	if s ~= nil then
		local selectorActive = false
		if type(s) == "number" and s == -100 then
			return spec.selectorActive < 0
		elseif type(s) == "number" and s == 100 then
			return spec.selectorActive > 0
		elseif type(s) == "number" then
			return spec.selectorActive == s
		else
			for _,selector in ipairs(s) do
				if selector == spec.selectorActive then selectorActive = true end
			end
			return selectorActive
		end
-- vanilla game selector group
	elseif g ~= nil then
		local groupActive = false
		if type(g) == "number" then
			return spec.selectorGroup == g
		else
			for _,selGroup in ipairs(g) do
				if selGroup == spec.selectorGroup then groupActive = true end
			end
		end
		return groupActive
	end
	return false
end		

function DashboardLive.getDashboardLiveBaler(self, dashboard)
	dbgprint("getDashboardLiveBaler : dblCommand: "..tostring(dashboard.dblCommand), 4)
	local spec = self.spec_DashboardLive
	local c = lower(dashboard.dblCommand)
	local returnValue = false
	if c == "isroundbale" then
		returnValue = getAttachedStatus(self, dashboard, "isroundbale", false)
	elseif c == "balesize" then
		returnValue = getAttachedStatus(self, dashboard, "balesize", 0)
	elseif c == "balecountanz" then
		returnValue = getAttachedStatus(self, dashboard, "balecountanz", 0)
	elseif c == "balecounttotal" then
		returnValue = getAttachedStatus(self, dashboard, "balecounttotal", 0)
	elseif c == "wrappedbalecountanz" then
		returnValue = getAttachedStatus(self, dashboard, "wrappedbalecountanz", 0)
	elseif c == "wrappedbalecounttotal" then
		returnValue = getAttachedStatus(self, dashboard, "wrappedbalecounttotal", 0)
	end
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveLSA(self, dashboard)
	local returnValue = getAttachedStatus(self, dashboard, "locksteeringaxle", false)
	dbgprint("getDashboardLiveLSA : returnValue: "..tostring(returnValue), 4)
	return returnValue
end

-- DEPRECATED! Moved to getDashboardLiveCombine()
function DashboardLive.getDashboardLiveCXP(self, dashboard)
	Logging.devWarning("ValueType `dbl.combineXP` is deprecated and will be removed in the future. Please use `dbl.combine` instead.")
	return DashboardLive.getDashboardLiveCombine(self, dashboard)

	--[[
	dbgprint("getDashboardLiveCXP : dblCommand: "..tostring(dashboard.dblCommand), 4)
	local spec = self.spec_DashboardLive
	local specXP = findSpecialization(self, "spec_xpCombine")
	local c = lower(dashboard.dblCommand)
	local returnValue = false
	if specXP ~= nil and specXP.mrCombineLimiter ~= nil then
		local mr = specXP.mrCombineLimiter
		if c == "tonperhour" then
			returnValue = mr.tonPerHour
		elseif c == "engineload" then
			returnValue = mr.engineLoad * mr.loadMultiplier
		elseif c == "yield" then
			returnValue = mr.yield
			if returnValue ~= returnValue then
				returnValue = 0
			end
		elseif c == "highmoisture" then
			returnValue = mr.highMoisture
		end
		dbgprint("combineXP returnValue: "..tostring(mr[c]), 4)
		return calculate(returnValue, spec.stack, dashboard)
	elseif c == "highmoisture" then
		dbgprint("combineXP returnValue ("..tostring(self:getFullName()).."): false (spec not found)", 4)
		return false
	end
	dbgprint("combineXP returnValue ("..tostring(self:getFullName()).."): none (spec not found)", 4)
	return calculate(returnValue, spec.stack, dashboard)
	--]]
end

function DashboardLive.getDashboardLivePrint(self, dashboard)
	dbgprint("getDashboardLivePrint : dblOption: "..tostring(dashboard.dblOption), 4)
	local spec = self.spec_DashboardLive
	
	local len = string.len(dashboard.textMask or "xxxx")
	local alignment = dashboard.textAlignment or "LEFT"
	
	local returnValue = trim(dashboard.dblOption or "", len, alignment)
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveFrontloader(self, dashboard)
	dbgprint("getDashboardLiveFrontloader : dblCommand: "..tostring(dashboard.dblCommand), 4)
	local spec = self.spec_DashboardLive
	local c = lower(dashboard.dblCommand)
	local returnValue = 0
	if c == "toolrotation" or c == "tooltranslation" or c == "istoolrotation" or c == "istooltranslation" then
		returnValue = getAttachedStatus(self, dashboard, c)
		dbgprint("getDashboardLiveFrontloader : "..c..": returnValue: "..tostring(returnValue), 4)
	end
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveMovingTool(self, dashboard)
	dbgprint("getDashboardLiveMovingTool : dblCommand: "..tostring(dashboard.dblCommand), 4)
	local spec = self.spec_DashboardLive
	local c = lower(dashboard.dblCommand)
	local s = dashboard.dblStateText or dashboard.dblState
	local o = dashboard.dblOption
	
	local returnValue = 0
	
	local specCyl = self.spec_cylindered
	if specCyl ~= nil then
	
		if c == "toolrotation" or c == "istoolrotation" then
			dbgprint(self:getFullName().." : movingTool - " .. c .. " - " .. s, 3)
			for toolIndex, tool in ipairs(specCyl.movingTools) do
				if toolIndex == tonumber(o) then
					local origin = tool.rotMax or 0
					local originDeg = math.deg(origin) * -1
					local rot = math.deg(tool.curRot[tool.rotationAxis]) * -1 -- - originDeg
					if s == "origin" then rot = rot - originDeg end
					if c == "toolrotation" then
						returnValue = rot
					elseif c == "istoolrotation" then
						if dashboard.dblMin ~= nil and dashboard.dblMax ~= nil then
							returnValue = rot >= dashboard.dblMin and rot <=dashboard.dblMax
						else
							print("Warning: valueType=\"dbl.base\" cmd=\"isToolRotation\": Missing value for min or max")
							returnValue = 0
						end
					end
				end
			end
		elseif c == "tooltranslation" or c == "istooltranslation" then
			dbgprint(self:getFullName().." : movingTool - " .. c .. " - " .. s, 3)
			for toolIndex, tool in ipairs(specCyl.movingTools) do
				if toolIndex == tonumber(dashboard.dblOption) then
					--local origin = tool.transMax or 0
					local trans = tool.curTrans[tool.translationAxis]
					if c == "tooltranslation" then
						returnValue = trans
					elseif c == "istooltranslation" then
						if dashboard.dblMin ~= nil and dashboard.dblMax ~= nil then
							returnValue = trans >= dashboard.dblMin and trans <=dashboard.dblMax
						else
							print("Warning: valueType=\"base\" cmd=\"istooltranslation\": Missing value for min or max")
							returnValue = 0
						end
					end
				end
			end
			dbgprint("getDashboardLiveMovingTool : "..c..": returnValue: "..tostring(returnValue), 4)
		end
	end
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveAnimation(self, dashboard)
	dbgprint("getDashboardLiveAnimation : dblCommand: "..tostring(dashboard.dblCommand), 2)
	local returnValue = 0
	local spec = self.spec_DashboardLive
	
	if dashboard.dblAttacherJointIndices ~= nil then
		returnValue = getAttachedStatus(self, dashboard, "animation", 0)
	else
		returnValue = (self.getAnimationTime ~= nil and self:getAnimationTime(dashboard.dblCommand) or 0)
	end
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLivePrecisionFarming(self, dashboard)
	dbgprint("getDashboardLivePrecisionFarming : dblCommand: "..tostring(dashboard.dblCommand), 4)
	local spec = self.spec_DashboardLive
	-- lets find any attached vehicle with a extendedSprayer specialization.
	-- in the end, we can only deal with one of them (same as precision farming dlc content)	
	local c = lower(dashboard.dblCommand)
	local o = dashboard.dblOption
	local t = dashboard.dblTrailer
	
	local returnValue = 0
	
	local specCropSensor
	if tonumber(t) ~= nil then 
		specCropSensor = findSpecialization(self, "spec_FS25_precisionFarming.cropSensor", t or 1)
	else
		specCropSensor = findLastSpecialization(self, "spec_FS25_precisionFarming.cropSensor")
	end
	
	if c == "cropsensor" then
		if specCropSensor ~= nil then
			dbgprint("cropSensor: returnValue: "..tostring(specCropSensor.isActive), 4)
			return specCropSensor.isActive
		else
			dbgprint("cropSensor: returnValue: set to false", 4)
			return false
		end
	end
	
	local specExtendedSprayer, pfVehicle
	if tonumber(t) ~= nil then
		specExtendedSprayer, pfVehicle = findSpecialization(self, "spec_FS25_precisionFarming.extendedSprayer", t)
	else
		specExtendedSprayer, pfVehicle = findLastSpecialization(self, "spec_FS25_precisionFarming.extendedSprayer")
	end
	if specExtendedSprayer ~= nil then
		dbgprint("found spec spec_FS25_precisionFarming.extendedSprayer in "..tostring(pfVehicle ~= nil and pfVehicle:getName() or "Unknown"), 4)

		local sourceVehicle, fillUnitIndex = FS25_precisionFarming.ExtendedSprayer.getFillTypeSourceVehicle(pfVehicle)
		local hasLimeLoaded, hasFertilizerLoaded = FS25_precisionFarming.ExtendedSprayer.getCurrentSprayerMode(pfVehicle)
	
		local returnValueFormat = "%.2f t/ha"
		
		-- soil type 
		if c == "soiltype" then
			if specExtendedSprayer.lastTouchedSoilType ~= 0 and specExtendedSprayer.soilMap ~= nil then
				local soilType = specExtendedSprayer.soilMap:getSoilTypeByIndex(specExtendedSprayer.lastTouchedSoilType)
				if soilType ~= nil and soilType.name ~= nil then
					--local len = string.len(dashboard.textMask or "xxxx")
					--local alignment = dashboard.textAlignment or RenderText.ALIGN_RIGHT
					--return trim(soilType.name, len, alignment)
					returnValue = soilType.name
				else 
					returnValue = false
				end
			end
		end	
		
		local sprayAmountAutoMode = specExtendedSprayer.sprayAmountAutoMode
		-- sprayAmountAutoMode
		if c == "sprayamountautomode" then
			return sprayAmountAutoMode
		end	
		
		local sprayFillType = sourceVehicle:getFillUnitFillType(fillUnitIndex)
		local fillTypeDesc = g_fillTypeManager:getFillTypeByIndex(sprayFillType)
		local massPerLiter = (fillTypeDesc.massPerLiter / FillTypeManager.MASS_SCALE)
		local applicationRate = 0
		
		-- lime values
		if hasLimeLoaded and (c == "phactual" or c == "phtarget" or c == "phchanged" or c == "applicationrate") then
		
			local phMap = specExtendedSprayer.pHMap
            local phActualInt = specExtendedSprayer.phActualValue 
            local phTargetInt = specExtendedSprayer.phTargetValue 
            
            local phActual = phMap:getPhValueFromInternalValue(phActualInt) or 0
            if c == "phactual" then
            	returnValue = phActual
            end
            
            local phTarget = phMap:getPhValueFromInternalValue(phTargetInt)	or 0		
			if c == "phtarget" then
            	returnValue = phTarget
            end
            
			local phChanged = 0
			if sprayAmountAutoMode then
                phChanged = phTarget - phActual
				applicationRate = specExtendedSprayer.lastLitersPerHectar * massPerLiter
			else 
				local requiredLitersPerHa = phMap:getLimeUsageByStateChange(specExtendedSprayer.sprayAmountManual)
            	phChanged = phMap:getPhValueFromChangedStates(specExtendedSprayer.sprayAmountManual)
				applicationRate = requiredLitersPerHa * massPerLiter
			end
			if c == "applicationrate" then
				returnValue = applicationRate
			end
			if c == "phchanged" then
				returnValue = phChanged
			end
			
            dbgrender("phActual: "..tostring(phActual),13,3)
            dbgrender("phTarget: "..tostring(phTarget),14,3)
            dbgrender("phChanged: "..tostring(phChanged),15,3)
            dbgrender("sprayAmountAutoMode: "..tostring(sprayAmountAutoMode),16,3)
			dbgrender("applicationRate: "..tostring(applicationRate),17,3)
		
		-- fertilizer part
		elseif hasFertilizerLoaded and (c == "nactual" or c == "ntarget" or c == "nchanged" or c == "applicationrate") then
			
			local nitrogenMap = specExtendedSprayer.nitrogenMap
			local nActualInt = specExtendedSprayer.nActualValue
			local nTargetInt = specExtendedSprayer.nTargetValue
			
			local nActual = nitrogenMap:getNitrogenValueFromInternalValue(nActualInt) or 0
			if c == "nactual" then 
				returnValue = nActual
			end
			
			local nTarget = nitrogenMap:getNitrogenValueFromInternalValue(nTargetInt) or 0
			if c == "ntarget" then
				returnValue = nTarget
			end	
			
			local nitrogenChanged = 0
			if sprayAmountAutoMode then
                nitrogenChanged = nTarget - nActual
			else 
            	nitrogenChanged = nitrogenMap:getNitrogenFromChangedStates(specExtendedSprayer.sprayAmountManual) or 0
			end
			if c == "nchanged" then
				returnValue = nitrogenChanged
			end
			
			local litersPerHectar
			if sprayAmountAutoMode then
				litersPerHectar = specExtendedSprayer.lastLitersPerHectar
			else
				litersPerHectar = nitrogenMap:getFertilizerUsageByStateChange(specExtendedSprayer.sprayAmountManual, sprayFillType)
			end
			
			if specExtendedSprayer.isSolidFertilizerSprayer then
				returnValueFormat = "%d kg/ha"
				applicationRate = litersPerHectar * massPerLiter * 1000
			elseif specExtendedSprayer.isLiquidFertilizerSprayer then
				returnValueFormat = "%d l/ha"
				applicationRate = litersPerHectar
			elseif specExtendedSprayer.isSlurryTanker then
				returnValueFormat = "%.1f mÂ³/ha"
				applicationRate = litersPerHectar / 1000
			elseif specExtendedSprayer.isManureSpreader then
				returnValueFormat = "%.1f t/ha"
				applicationRate = litersPerHectar * massPerLiter
			end
			if c == "applicationrate" then
				returnValue = applicationRate
			end
			
            dbgrender("nActual: "..tostring(nActual),13,3)
            dbgrender("nTarget: "..tostring(nTarget),14,3)
            dbgrender("nChanged: "..tostring(nitrogenChanged),15,3)
            dbgrender("sprayAmountAutoMode: "..tostring(sprayAmountAutoMode),16,3)
            dbgrender("litersPerHectar: "..tostring(litersPerHectar),17,3)
			dbgrender("applicationRate: "..tostring(applicationRate),18,3)
        end
		
		if o == "text" and type(returnValue) == "number" then
			dbgprint("returnValueFormat: "..tostring(returnValueFormat), 4)
			dbgprint("returnValue: "..tostring(returnValue), 4)
			returnValue = string.format(returnValueFormat, tostring(returnValue))
		end
	
		if dashboard.textMask ~= nil and returnValue ~= nil then
			local len = string.len(dashboard.textMask)
			local alignment = dashboard.textAlignment or RenderText.ALIGN_RIGHT
			dbgprint("trimmed returnValue: "..tostring(returnValue), 4)
			returnValue = trim(tostring(returnValue), len, alignment)
		end
		dbgrender("returnValue: "..tostring(returnValue), 19, 3)
	end
	return calculate(returnValue, spec.stack, dashboard)
end

function DashboardLive.getDashboardLiveCVT(self, dashboard)
	dbgprint("getDashboardLiveCVT : dblCommand: "..tostring(dashboard.dblCommand), 4)
	dbgprint("getDashboardLiveCVT : dblState: "..tostring(dashboard.dblState), 4)
	local c = dashboard.dblCommand
	local s = dashboard.dblState
	local returnValue = false
	
	local spec = self.spec_CVTaddon
	local specDBL = self.spec_DashboardLive
	
	if spec ~= nil and type(c)=="string" then
		local cvtValueFunc = "forDBL_"..c
		local cvtValueFuncOld = "forDBL_"..lower(c)
		local cvtValue = spec[cvtValueFunc] or spec[cvtValueFuncOld] -- ensure backward compatability
		dbgprint("cvtValue = "..tostring(cvtValue), 4)
		if s ~= nil then
			if tonumber(s) ~= nil then
				returnValue = tostring(cvtValue) == tostring(s)
			else
				local states = string.split(tostring(s), " ")
				if states ~= nil and type(states) == "table" then
					for _, state in pairs(states) do
						returnValue = returnValue or (tostring(cvtValue) == tostring(state))
					end
				end
			end
		else 
			returnValue = cvtValue or DashboardLive:getDefaultValue(dashboard)
		end
	else
		returnValue = DashboardLive:getDefaultValue(dashboard)
	end
	
	dbgprint("getDashboardLiveCVT : returnValue: "..tostring(returnValue), 4)
	return calculate(returnValue, specDBL.stack, dashboard)
end

function DashboardLive.getDashboardLiveRDS(self, dashboard)
	dbgprint("getDashboardLiveRDS : dblCommand: "..tostring(dashboard.dblCommand), 4)
	dbgprint("getDashboardLiveRDS : dblState: "..tostring(dashboard.dblState), 4)
	local c = dashboard.dblCommand
	local s = dashboard.dblState
	local returnValue = false
	
	local spec = self.spec_RealisticDamageSystem
	local specDBL = self.spec_DashboardLive
	
	if spec ~= nil and type(c)=="string" then
		local rdsValueFunc = "forDBL_"..c
		local rdsValue = spec[rdsValueFunc]
		if s ~= nil then
			if tonumber(s) ~= nil then
				returnValue = tostring(rdsValue) == tostring(s)
			else
				local states = string.split(tostring(s), " ")
				if states ~= nil and type(states) == "table" then
					for _, state in pairs(states) do
						returnValue = returnValue or (tostring(rdsValue) == tostring(state))
					end
				end
			end
		else 
			returnValue = rdsValue or DashboardLive:getDefaultValue(dashboard)
		end
	else
		returnValue = DashboardLive:getDefaultValue(dashboard)
	end
	
	dbgprint("getDashboardLiveRDS : returnValue: "..tostring(returnValue), 4)
	return calculate(returnValue, specDBL.stack, dashboard)
end

function DashboardLive.getDashboardLiveRGPS(self, dashboard)
	dbgprint("getDashboardLiveRGPS : dblCommand: "..tostring(dashboard.dblCommand), 4)
	dbgprint("getDashboardLiveRGPS : dblState: "..tostring(dashboard.dblState), 4)
	local c = dashboard.dblCommand
	local s = dashboard.dblState
	local returnValue = false
	
	local spec = self.spec_realGPS
	local specDBL = self.spec_DashboardLive
	
	if spec ~= nil and type(c)=="string" then
		local valueFunc = "forDBL_"..c
		local value = spec[valueFunc]
		if s ~= nil then
			if tonumber(s) ~= nil then
				returnValue = tostring(value) == tostring(s)
			else
				local states = string.split(tostring(s), " ")
				if states ~= nil and type(states) == "table" then
					for _, state in pairs(states) do
						returnValue = returnValue or (tostring(value) == tostring(state))
					end
				end
			end
		else 
			returnValue = value or DashboardLive:getDefaultValue(dashboard)
		end
	else
		returnValue = DashboardLive:getDefaultValue(dashboard)
	end
	
	dbgprint("getDashboardLiveRGPS : returnValue: "..tostring(returnValue), 4)
	return calculate(returnValue, specDBL.stack, dashboard)
end

function DashboardLive.getDashboardLiveADS(self, dashboard)
	dbgprint("getDashboardLiveADS : dblCommand: "..tostring(dashboard.dblCommand), 4)
	dbgprint("getDashboardLiveADS : dblState: "..tostring(dashboard.dblState), 4)
	local c = dashboard.dblCommand
	--local s = dashboard.dblState
	local returnValue = false
	
	local spec = self.spec_AdvancedDamageSystem
	local specDBL = self.spec_DashboardLive
	
	if spec ~= nil and type(c)=="string" then
		local indicator = spec.activeIndicators ~= nil and spec.activeIndicators[c] or nil
		returnValue = indicator ~= nil and indicator.isActive or false
	end
	
	dbgprint("getDashboardLiveADS : returnValue: "..tostring(returnValue), 4)
	return calculate(returnValue, specDBL.stack, dashboard)
end

--[[ DEPRECATED!
function DashboardLive.getDashboardLiveRHM(self, dashboard)
	Logging.devWarning("ValueType `dbl.rhm` is deprecated and will be removed in the future. Please use `dbl.combine` instead.")

	dbgprint("getDashboardLiveRHM : dblCommand: "..tostring(dashboard.dblCommand), 2)
	dbgprint("getDashboardLiveRHM : dblState: "..tostring(dashboard.dblState), 2)
	local c = dashboard.dblCommand
	local s = dashboard.dblState
	local returnValue = false

	local spec = findSpecialization(self, "spec_rhm_Combine")
	local specDBL = self.spec_DashboardLive

	if spec ~= nil and spec.isRhmCombine == true and type(c) == "string" then
		local rhmValue = spec["forDBL_"..c]
		if rhmValue == nil then
			rhmValue = spec["forDBL_"..lower(c)]
		end
		dbgprint("rhmValue = "..tostring(rhmValue), 2)
		if s ~= nil then
			if tonumber(s) ~= nil then
				returnValue = tostring(rhmValue) == tostring(s)
			else
				local states = string.split(tostring(s), " ")
				if states ~= nil and type(states) == "table" then
					for _, state in pairs(states) do
						returnValue = returnValue or (tostring(rhmValue) == tostring(state))
					end
				end
			end
		elseif rhmValue ~= nil then
			returnValue = rhmValue
		else
			returnValue = DashboardLive:getDefaultValue(dashboard)
		end
		if type(returnValue) == "number" and returnValue ~= returnValue then
			returnValue = 0
		end
	else
		local opt = lower(dashboard.dblOption)
		if opt == "fallbackmotorload" then
			returnValue = (self.getMotorLoadPercentage ~= nil and ((self:getMotorLoadPercentage() or 0) * 100))
				or (self.spec_motorized and self.spec_motorized.smoothedLoadPercentage and (self.spec_motorized.smoothedLoadPercentage * 100))
				or 0
		elseif opt == "fallbackmotorload80" then
			returnValue = ((self.getMotorLoadPercentage ~= nil and (self:getMotorLoadPercentage() or 0))
				or (self.spec_motorized and self.spec_motorized.smoothedLoadPercentage)
				or 0) * 80
		else
			returnValue = DashboardLive:getDefaultValue(dashboard)
		end
	end

	dbgprint("getDashboardLiveRHM : returnValue: "..tostring(returnValue), 2)
	return calculate(returnValue, specDBL.stack, dashboard)
end
--]]

function DashboardLive:onUpdate(dt)
	local spec = self.spec_DashboardLive
	
	-- delayTime
	if spec.delayTime > 0 then
		spec.delayTime = spec.delayTime - dt
	else
		spec.delayTime = 0
		spec.targetFillLevel = nil
	end
	
	if self:getIsActiveForInput(true) then
		-- get active vehicle
		spec.selectorActive = getIndexOfActiveImplement(self:getRootVehicle())
		spec.selectorGroup = self.currentSelection.subIndex or 0
	end
end

function DashboardLive:onUpdateTick(dt)
	local spec = self.spec_DashboardLive
	local specDis = self.spec_dischargeable
	local dspec = self.spec_dashboard
	local mspec = self.spec_motorized
	local adsActive = adsManagesEngineTemperature(self)
	local syncAllowed = false
	
	spec.syncTimer = spec.syncTimer + dt
	if spec.syncTimer > DashboardLive.SYNCDELAY then
		syncAllowed = true
		spec.syncTimer = 0
	end
	
	-- sync server to client data
	if self.isServer then
		
		-- sync currentDischargeState with server
		if specDis ~= nil then
			spec.currentDischargeState = specDis.currentDischargeState
			if spec.currentDischargeState ~= spec.lastDischargeState then
				spec.lastDischargeState = spec.currentDischargeState
				spec.needsSyncServerToClient = true
			end
		end
	
		-- sync motor temperature
--		if self.getIsMotorStarted ~= nil and self:getIsMotorStarted() then

		if mspec ~= nil then
			if not adsActive then	
				spec.motorTemperature = mspec.motorTemperature.value
			end
			spec.fanEnabled = mspec.motorFan.enabled
			spec.lastFuelUsage = mspec.lastFuelUsage
			spec.lastDefUsage = mspec.lastDefUsage
			spec.lastAirUsage = mspec.lastAirUsage
			
			if not adsActive and spec.motorTemperature ~= mspec.motorTemperature.valueSend then
				spec.needsSyncServerToClient = true
			end
			
			if spec.fanEnabled ~= spec.fanEnabledLast then
				spec.fanEnabledLast = spec.fanEnabled
				spec.needsSyncServerToClient = true
			end
		end
		if spec.needsSyncServerToClient and syncAllowed then
			--SyncServer2ClientEvent.sendEvent(self, spec.motorTemperature, spec.fanEnabled, spec.lastFuelUsage, spec.lastDefUsage, spec.lastAirUsage, spec.currentDischargeState)
			if mspec ~= nil then mspec.motorTemperature.valueSend = spec.motorTemperature end
			self:raiseDirtyFlags(spec.dirtyFlag)
			spec.needsSyncServerToClient = false
		end
	end
	
	-- sync client with or to server data
	if self.isClient and not self.isServer then
	
		-- sync motor data
--		if self.getIsMotorStarted ~= nil and self:getIsMotorStarted() then
		if mspec ~= nil then
			if not adsActive then 
				mspec.motorTemperature.value = spec.motorTemperature
			end
			mspec.motorFan.enabled = spec.fanEnabled
			mspec.lastFuelUsage = spec.lastFuelUsage
			mspec.lastDefUsage = spec.lastDefUsage
			mspec.lastAirUsage = spec.lastAirUsage
		end
		
		-- sync currentDischargeState from server
		if specDis ~= nil then
			specDis.currentDischargeState = spec.currentDischargeState
		end

		-- trigger syncClient2Server event
		if spec.needsSyncClientToServer then
			local name = self.getFullName ~= nil and self:getFullName() or "unknown"
			dbgprint("C2S sync triggered for: "..name, 2)
---@diagnostic disable-next-line: undefined-global
			SyncClient2ServerEvent.sendEvent(self, spec.maxPageGroup, spec.pageGroups, spec.orientation, spec.leaveTime)
			spec.needsSyncClientToServer = false
		end
	end
		
	-- switch light/dark mode
	if spec.dashboardsNeedUpdate then
	
		-- force update of all dashboards
		self:updateDashboards(dspec.groupDashboards, dt, true)
		self:updateDashboards(dspec.tickDashboards, dt, true)
		self:updateDashboards(dspec.criticalDashboards, dt, true)
		for _, dashboards in pairs(dspec.dashboardsByValueType) do
			self:updateDashboards(dashboards, dt, true)
		end
	
		spec.dashboardsNeedUpdate = false
		spec.darkModeLast = spec.darkMode
	end
end

function DashboardLive:onDraw()
	local spec = self.spec_DashboardLive

-- Debug informations
	if self.spec_combine ~= nil then
		dbgrender("chopper: "..tostring(self.spec_combine.chopperPSenabled), 23, 3)
		dbgrender("swath: "..tostring(self.spec_combine.strawPSenabled), 24, 3)
		dbgrender("filling: "..tostring(self.spec_combine.isFilling), 25, 3)
	end
	if self.spec_dischargeable ~= nil then
		dbgrenderTable(self.spec_dischargeable, 0, 3)
		dbgrender("dischargeState: "..tostring(self.spec_dischargeable:getDischargeState()), 26, 3)
	end
	if self.spec_globalPositioningSystem ~= nil then
		dbgrenderTable(self.spec_globalPositioningSystem.guidanceData, 1, 3)
	end
	if g_currentMission.hud.controlledVehicle == self then
		dbgrender("fovLast: "..tostring(spec.fovLast), 20, 3)
		dbgrender("zoomPerm: "..tostring(spec.zoomPerm), 21, 3)
	end
end

DashboardLiveKeepActive = {}
function DashboardLiveKeepActive:update(dt)
	g_inputBinding:registerActionEvent('DBL_HUDVISIBILITY_FULL', self, DashboardLive.HUDVISIBILITY, false, true, false, true)
	g_inputBinding:registerActionEvent('DBL_HUDVISIBILITY_PART', self, DashboardLive.HUDVISIBILITY, false, true, false, true)

	-- enable crosshair for InteractiveControl if it's present and the hud is invisible
	if g_currentMission.interactiveControl ~= nil and not g_currentMission.hud:getIsVisible() then
		if g_currentMission.interactiveControl:isInteractiveControlActivated() then
			setTextColor(unpack(DashboardLive.crosshairColor))
			renderText(0.496, 0.495, 0.018, "+")
		end
		
		local vehicle = g_currentMission.hud.controlledVehicle
		if vehicle ~= nil then
			local icspec = vehicle.spec_interactiveControl
			if vehicle.isClient and icspec ~= nil then
				local isIndoor = vehicle:isIndoorActive()
				local isOutdoor = vehicle:isOutdoorActive()
				vehicle:updateInteractiveController(isIndoor, isOutdoor, vehicle:getIsActiveForInput(true))
			end
		end
	end
end
addModEventListener(DashboardLiveKeepActive)